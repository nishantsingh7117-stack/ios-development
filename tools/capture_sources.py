#!/usr/bin/env python3
"""Capture reviewed working-tree changes without copying Git history or build output."""

import argparse
import difflib
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

from source_privacy import sanitize_text
from prepare_sources import UPSTREAMS

ROOT = Path(__file__).resolve().parents[1]


def git(source: Path, *args: str) -> bytes:
    return subprocess.check_output(["git", "-C", str(source), *args])


def capture(app: str, source: Path, brands: tuple[str, ...], replace_reviewed: bool = False) -> None:
    recipe = ROOT / "recipes" / app
    config = json.loads((recipe / "source.json").read_text())
    revision = git(source, "rev-parse", "HEAD").decode().strip()
    if revision != config["revision"]:
        raise ValueError("Source HEAD does not match the pinned upstream revision")
    existing_overlay = recipe / "overlay"
    if existing_overlay.exists() and not replace_reviewed:
        raise ValueError("Recipe already has an overlay; review its changes and use --replace-reviewed to back it up and replace it")
    if existing_overlay.exists():
        backup_root = ROOT / ".build" / "recipe-backups"
        backup_root.mkdir(parents=True, exist_ok=True)
        backup = Path(tempfile.mkdtemp(prefix=f"{app}-", dir=backup_root)) / "recipe"
        shutil.copytree(recipe, backup)
    changed = git(source, "diff", "--name-only", "HEAD").decode().splitlines()
    added = git(source, "ls-files", "--others", "--exclude-standard").decode().splitlines()
    prefixes = {
        "cloudplay": ("Apps/Stratix/", "Packages/"),
        "tvos-browser": ("_Project/",),
        "noop": ("Strand/", "StrandiOS/", "Packages/"),
    }[app]
    patch: list[str] = []
    inventory: dict[str, str] = {}
    for name in sorted(set(changed + added)):
        if not name.startswith(prefixes) and not (app == "noop" and name == "project.yml"):
            continue
        path = source / name
        if not path.is_file() or path.is_symlink():
            raise ValueError(f"Unsupported source deletion or symlink: {name}")
        if any(part in {"xcuserdata", ".build", "DerivedData"} for part in Path(name).parts):
            continue
        data = path.read_bytes()
        try:
            current = sanitize_text(data.decode("utf-8"), app, brands)
            original = None
            if name not in added:
                original = git(source, "show", f"HEAD:{name}").decode("utf-8")
                if app != "noop":
                    original = sanitize_text(original, app)
        except UnicodeDecodeError:
            current = None
            original = None
        if name in added or current is None:
            target = recipe / "overlay" / name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data if current is None else current.encode())
            inventory[f"overlay/{name}"] = hashlib.sha256(target.read_bytes()).hexdigest()
        else:
            patch.extend(difflib.unified_diff(
                original.splitlines(keepends=True), current.splitlines(keepends=True),
                fromfile=f"a/{name}", tofile=f"b/{name}",
            ))
    (recipe / "changes.patch").write_text("".join(patch))
    actual = {f"overlay/{p.relative_to(existing_overlay).as_posix()}" for p in existing_overlay.rglob("*") if p.is_file()}
    if actual != set(inventory):
        raise ValueError("Stale overlay files detected; old recipe was backed up. Review before publishing.")
    inventory["changes.patch"] = hashlib.sha256((recipe / "changes.patch").read_bytes()).hexdigest()
    (recipe / "checksums.json").write_text(json.dumps(inventory, indent=2, sort_keys=True) + "\n")
    print(f"Captured {app}: {len(inventory)} verified recipe files")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("app", choices=UPSTREAMS)
    parser.add_argument("source", type=Path)
    parser.add_argument("--private-brand", action="append", default=[])
    parser.add_argument("--replace-reviewed", action="store_true", help="Back up and replace an existing reviewed recipe")
    options = parser.parse_args()
    capture(options.app, options.source.resolve(), tuple(options.private_brand), options.replace_reviewed)
