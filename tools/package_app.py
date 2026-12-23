#!/usr/bin/env python3
"""Prompt for an app and output kind, then build a local tvOS app or Xcode archive."""

import argparse
import json
import os
from pathlib import Path
import plistlib
import re
import subprocess
import sys

from prepare_sources import ROOT, prepare, recipe_fingerprint, verified_files


def prompt_choice(label: str, choices: tuple[str, ...]) -> str:
    response = input(f"{label} ({'/'.join(choices)}): ").strip()
    if response not in choices:
        raise ValueError(f"{label} must be one of {', '.join(choices)}")
    return response


def build_command(app: str, config: dict, options: argparse.Namespace) -> list[str]:
    if options.kind != "simulator":
        if not options.team or not re.fullmatch(r"[A-Z0-9]{10}", options.team):
            raise ValueError("A local Apple development team is required for signed builds")
        if not options.bundle_id or not re.fullmatch(r"[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+){2,}", options.bundle_id):
            raise ValueError("A unique local reverse-DNS bundle ID is required for signed builds")
        if options.bundle_id.startswith("org.example."):
            raise ValueError("Replace the example bundle ID for signed builds")
    if options.install_to and options.kind != "device":
        raise ValueError("--install-to is only supported for signed device builds")
    destination = options.destination or (
        "generic/platform=tvOS Simulator" if options.kind == "simulator" else "generic/platform=tvOS"
    )
    command = ["xcodebuild"]
    container = "workspace" if "workspace" in config else "project"
    command += [
        f"-{container}", config[container], "-scheme", config["scheme"],
        "-configuration", "Release" if options.kind == "archive" else "Debug",
        "-destination", destination, "-derivedDataPath", str(ROOT / ".build" / "derived" / app / options.kind),
    ]
    if config.get("minimum_build_target"):
        command.append(f"TVOS_DEPLOYMENT_TARGET={config['minimum_build_target']}")
    if config.get("build_architecture"):
        command.append(f"ARCHS={config['build_architecture']}")
    if options.kind == "simulator":
        command.append("CODE_SIGNING_ALLOWED=NO")
    else:
        command += [f"DEVELOPMENT_TEAM={options.team}", f"PRODUCT_BUNDLE_IDENTIFIER={options.bundle_id}"]
        if options.allow_provisioning_updates:
            command.append("-allowProvisioningUpdates")
    if options.kind == "archive":
        command += ["-archivePath", str(ROOT / "artifacts" / app / "Application.xcarchive"), "archive"]
    else:
        command.append("build")
    return command


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app", choices=["cloudplay", "tvos-browser"])
    parser.add_argument("--kind", choices=["simulator", "device", "archive"])
    parser.add_argument("--destination", help="An xcodebuild destination, not stored in the repository")
    parser.add_argument("--team", default=os.environ.get("APPLE_DEVELOPMENT_TEAM"))
    parser.add_argument("--bundle-id", default=os.environ.get("APP_BUNDLE_ID"))
    parser.add_argument("--allow-provisioning-updates", action="store_true")
    parser.add_argument("--install-to", help="Explicitly requested device identifier; never persisted")
    options = parser.parse_args()
    options.app = options.app or prompt_choice("App", ("cloudplay", "tvos-browser"))
    options.kind = options.kind or prompt_choice("Output", ("simulator", "device", "archive"))
    if options.kind != "simulator":
        options.team = options.team or input("Local Apple development team (not saved): ").strip()
        options.bundle_id = options.bundle_id or input("Local bundle identifier (not saved): ").strip()
    config = json.loads((ROOT / "recipes" / options.app / "source.json").read_text())
    verified_files(ROOT / "recipes" / options.app)
    command = build_command(options.app, config, options)
    source = ROOT / ".build" / "sources" / options.app
    if not source.exists():
        source = prepare(options.app)
    marker = source / ".git" / "recipe-fingerprint"
    if not marker.is_file() or marker.read_text() != recipe_fingerprint(ROOT / "recipes" / options.app):
        raise ValueError("Prepared source is incomplete or stale; preserve local edits and prepare a fresh tree")
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=source).decode().strip()
    if revision != config["revision"]:
        raise ValueError("Prepared source revision differs from the recipe")
    subprocess.run(command, cwd=source, check=True)
    if options.kind == "archive":
        products = ROOT / "artifacts" / options.app / "Application.xcarchive" / "Products" / "Applications"
    else:
        platform = "appletvsimulator" if options.kind == "simulator" else "appletvos"
        products = ROOT / ".build" / "derived" / options.app / options.kind / "Build" / "Products" / f"Debug-{platform}"
    bundle_name = config["app_bundle"]
    if Path(bundle_name).name != bundle_name or not bundle_name.endswith(".app"):
        raise ValueError("Recipe must name a single application bundle")
    application = products / bundle_name
    if not (application / "Info.plist").is_file():
        raise ValueError("Expected application bundle is missing")
    with (application / "Info.plist").open("rb") as handle:
        info = plistlib.load(handle)
    if options.kind != "simulator":
        subprocess.run(["codesign", "--verify", "--deep", "--strict", str(application)], check=True)
    print(f"Built {info.get('CFBundleDisplayName', info['CFBundleName'])} "
          f"{info['CFBundleShortVersionString']} ({info['CFBundleVersion']}): {application}")
    if options.install_to:
        subprocess.run(
            ["xcrun", "devicectl", "device", "install", "app", "--device", options.install_to, str(application)],
            check=True,
        )
        subprocess.run(
            ["xcrun", "devicectl", "device", "info", "apps", "--device", options.install_to,
             "--bundle-id", info["CFBundleIdentifier"]],
            check=True,
        )


if __name__ == "__main__":
    try:
        main()
    except (ValueError, EOFError) as error:
        print(f"Packaging stopped: {error}", file=sys.stderr)
        sys.exit(1)
    except subprocess.CalledProcessError as error:
        print(f"Packaging failed: {error.cmd[0]} exited with status {error.returncode}", file=sys.stderr)
        sys.exit(error.returncode)
