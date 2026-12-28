#!/usr/bin/env python3
"""Fetch a pinned upstream revision, normalize metadata, and apply verified changes."""

import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import shutil
import subprocess

from source_privacy import sanitize_text

ROOT = Path(__file__).resolve().parents[1]
UPSTREAMS = {
    "cloudplay": "https://github.com/nafields/stratix.git",
    "tvos-browser": "https://github.com/jvanakker/tvOSBrowser.git",
    "noop": "https://github.com/ryanbr/noop.git",
}


def run(*args: str, cwd: Path) -> None:
    subprocess.run(args, cwd=cwd, check=True)


def verified_files(recipe: Path) -> list[Path]:
    inventory = json.loads((recipe / "checksums.json").read_text())
    paths = []
    for name, digest in inventory.items():
        relative = PurePosixPath(name)
        if relative.is_absolute() or ".." in relative.parts:
            raise ValueError("Recipe path escapes its directory")
        path = recipe / relative
        if path.is_symlink() or not path.is_file():
            raise ValueError(f"Recipe file missing or not regular: {name}")
        if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f"Recipe checksum mismatch: {name}")
        paths.append(path)
    actual = {p for p in (recipe / "overlay").rglob("*") if p.is_file()} if (recipe / "overlay").exists() else set()
    if not actual.issubset(set(paths)) or recipe / "changes.patch" not in paths:
        raise ValueError("Recipe contains unverified changes")
    return paths


def recipe_fingerprint(recipe: Path) -> str:
    return hashlib.sha256(
        (recipe / "source.json").read_bytes() + (recipe / "checksums.json").read_bytes()
    ).hexdigest()


def prepare(app: str) -> Path:
    recipe = ROOT / "recipes" / app
    config = json.loads((recipe / "source.json").read_text())
    if config["repository"] != UPSTREAMS[app] or not re.fullmatch(r"[a-f0-9]{40}", config["revision"]):
        raise ValueError("Unexpected upstream or invalid revision")
    files = verified_files(recipe)
    destination = ROOT / ".build" / "sources" / app
    if destination.exists():
        raise ValueError(f"Source already exists: {destination}. Refusing to overwrite local work.")
    destination.mkdir(parents=True)
    run("git", "init", "--quiet", cwd=destination)
    run("git", "remote", "add", "origin", config["repository"], cwd=destination)
    run("git", "fetch", "--depth", "1", "origin", config["revision"], cwd=destination)
    run("git", "checkout", "--detach", "--quiet", "FETCH_HEAD", cwd=destination)
    # NOOP uses a checked-in, parameterized project spec rather than machine-specific project settings.
    tracked = [] if app == "noop" else subprocess.check_output(
        ["git", "ls-files", "-z"], cwd=destination
    ).decode().split("\0")
    for name in tracked:
        if not name:
            continue
        path = destination / name
        if path.is_symlink():
            continue
        try:
            original = path.read_text()
        except UnicodeDecodeError:
            continue
        normalized = sanitize_text(original, app)
        if normalized != original:
            path.write_text(normalized)
    run("git", "apply", "--check", str(recipe / "changes.patch"), cwd=destination)
    run("git", "apply", str(recipe / "changes.patch"), cwd=destination)
    for path in files:
        if path == recipe / "changes.patch":
            continue
        target = destination / path.relative_to(recipe / "overlay")
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, target)
    (destination / ".git" / "recipe-fingerprint").write_text(recipe_fingerprint(recipe))
    print(f"Prepared {app} at {destination}")
    return destination


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("app", choices=UPSTREAMS)
    prepare(parser.parse_args().app)
