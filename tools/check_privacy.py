#!/usr/bin/env python3
"""Fail closed on common private data in tracked or publishable files; never print values."""

import argparse
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
RULES = {
    "private key": re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
    "GitHub token": re.compile(r"\b(?:gh[pousr]_[A-Za-z0-9_]{20,}|github_pat_[A-Za-z0-9_]{30,})\b"),
    "JWT": re.compile(r"\beyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}\b"),
    "personal home path": re.compile(r"(?:/Users/|/home/)[A-Za-z0-9._-]+"),
    "Apple device identifier": re.compile(r"\b[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}\b"),
    "email address": re.compile(r"\b[A-Za-z0-9._%+-]+@(?![0-9]+x\.(?:png|jpe?g)\b)[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b"),
}
FORBIDDEN_SUFFIXES = {".p12", ".p8", ".pem", ".key", ".mobileprovision", ".provisionprofile", ".ipa", ".log", ".db"}
FORBIDDEN_PARTS = {".build", "artifacts", "xcuserdata", "DerivedData", "LocalBuild"}


def findings(path: str, data: bytes, denied: tuple[str, ...] = ()) -> list[tuple[int, str]]:
    relative = Path(path)
    if relative.suffix.lower() in FORBIDDEN_SUFFIXES or FORBIDDEN_PARTS.intersection(relative.parts):
        return [(0, "private/generated file")]
    if relative.name.startswith(".env") and relative.name != ".env.example":
        return [(0, "environment file")]
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError:
        if relative.suffix.lower() != ".png":
            return [(0, "unreviewed binary")]
        return []
    results = []
    for number, line in enumerate(text.splitlines(), 1):
        results.extend((number, name) for name, rule in RULES.items() if rule.search(line))
        if any(value.casefold() in line.casefold() for value in denied if value):
            results.append((number, "locally denied identifier"))
        if relative.suffix in {".patch", ".pbxproj", ".xcconfig"} and re.search(
            r"\b(?:DEVELOPMENT_TEAM|DevelopmentTeam)\s*=\s*\"?[A-Z0-9]{10}", line
        ):
            results.append((number, "embedded signing team"))
    return results


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--deny", action="append", default=[], help="Additional local identifier; not saved")
    options = parser.parse_args()
    names = subprocess.check_output(
        ["git", "ls-files", "--cached", "--others", "--exclude-standard", "-z"], cwd=ROOT
    ).decode().split("\0")
    failures = 0
    for name in sorted(set(filter(None, names))):
        path = ROOT / name
        if path.is_symlink() or not path.is_file():
            print(f"{name}: unsupported or missing file")
            failures += 1
            continue
        for line, rule in findings(name, path.read_bytes(), tuple(options.deny)):
            print(f"{name}:{line}: {rule}")
            failures += 1
    print(f"Privacy check: {'FAIL' if failures else 'PASS'} ({len(set(filter(None, names)))} files)")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
