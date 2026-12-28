import argparse
import hashlib
import io
import json
from pathlib import Path
import sys
import tempfile
import unittest
import zipfile
from unittest.mock import patch
import plistlib

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

from check_privacy import findings
import capture_sources
from package_app import build_command, package_sideload_ipa
import package_app
from prepare_sources import ROOT, UPSTREAMS, recipe_fingerprint, verified_files
from source_privacy import sanitize_text


class SourcePrivacyTests(unittest.TestCase):
    def test_normalizes_signing_and_private_brand_without_losing_test_suffix(self):
        source = (
            'DEVELOPMENT_TEAM = ABCDE12345;\n'
            'PRODUCT_BUNDLE_IDENTIFIER = com.person.game.UITests;\n'
            'let name = "PlayerCloud"\n'
            'let clientID = "public-oauth-client"\n'
        )
        result = sanitize_text(source, "cloudplay", ("PlayerCloud",))
        self.assertIn('DEVELOPMENT_TEAM = "";', result)
        self.assertIn("org.example.cloudplay.UITests;", result)
        self.assertIn('"CloudPlay"', result)
        self.assertIn('"public-oauth-client"', result)
        self.assertEqual(sanitize_text(result, "cloudplay"), result)

    def test_normalizes_home_paths(self):
        source = "/Users" + "/developer/private/project"
        self.assertEqual(sanitize_text(source, "cloudplay"), "${HOME}/private/project")

    def test_reports_private_values_without_echoing_them(self):
        token = "ghp_" + "a" * 36
        email = "person" + "@" + "mail.example"
        matches = findings("source.swift", f"{token}\n{email}".encode())
        self.assertEqual(matches, [(1, "GitHub token"), (2, "email address")])
        self.assertNotIn(token, repr(matches))

    def test_asset_scale_suffix_is_not_an_email(self):
        self.assertEqual(findings("checksums.json", b'{"Icon copy@2x.png": "hash"}'), [])

    def test_ignored_private_file_is_rejected_if_tracked(self):
        self.assertEqual(findings(".build/session.db", b""), [(0, "private/generated file")])
        self.assertEqual(findings(".env.production", b""), [(0, "environment file")])


class RecipeIntegrityTests(unittest.TestCase):
    def test_current_recipes_have_complete_valid_checksums(self):
        for app in UPSTREAMS:
            with self.subTest(app=app):
                self.assertTrue(verified_files(ROOT / "recipes" / app))

    def test_capture_keeps_source_changes_under_ignored_checkout(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            recipe = root / "recipes" / "noop"
            recipe.mkdir(parents=True)
            (recipe / "source.json").write_text('{"revision": "pinned"}')
            checkout = root / ".build" / "sources" / "noop"
            checkout.mkdir(parents=True)
            (checkout / "project.yml").write_text("name: Updated\n")
            with patch.object(capture_sources, "ROOT", root), patch.object(
                capture_sources, "git", side_effect=[b"pinned\n", b"project.yml\n", b"", b"name: Original\n"]
            ):
                capture_sources.capture("noop", checkout, ())
            self.assertIn("+name: Updated", (recipe / "changes.patch").read_text())

    def test_modified_overlay_fails_verification(self):
        with tempfile.TemporaryDirectory() as temporary:
            recipe = Path(temporary)
            (recipe / "overlay").mkdir()
            overlay = recipe / "overlay" / "source.swift"
            overlay.write_text("original")
            patch = recipe / "changes.patch"
            patch.write_text("")
            inventory = {
                "changes.patch": hashlib.sha256(b"").hexdigest(),
                "overlay/source.swift": hashlib.sha256(b"original").hexdigest(),
            }
            (recipe / "checksums.json").write_text(json.dumps(inventory))
            self.assertTrue(verified_files(recipe))
            overlay.write_text("changed")
            with self.assertRaisesRegex(ValueError, "checksum mismatch"):
                verified_files(recipe)

    def test_unlisted_overlay_is_rejected(self):
        with tempfile.TemporaryDirectory() as temporary:
            recipe = Path(temporary)
            (recipe / "overlay").mkdir()
            (recipe / "overlay" / "unreviewed.swift").write_text("extra")
            (recipe / "changes.patch").write_text("")
            (recipe / "checksums.json").write_text(json.dumps({"changes.patch": hashlib.sha256(b"").hexdigest()}))
            with self.assertRaisesRegex(ValueError, "unverified changes"):
                verified_files(recipe)

    def test_fingerprint_changes_with_recipe_metadata(self):
        with tempfile.TemporaryDirectory() as temporary:
            recipe = Path(temporary)
            (recipe / "source.json").write_text('{"revision": "old"}')
            (recipe / "checksums.json").write_text("{}")
            previous = recipe_fingerprint(recipe)
            (recipe / "source.json").write_text('{"revision": "new"}')
            self.assertNotEqual(recipe_fingerprint(recipe), previous)


class BuildCommandTests(unittest.TestCase):
    def options(self, **overrides):
        values = dict(kind="simulator", team=None, bundle_id=None, destination=None,
                      install_to=None, allow_provisioning_updates=False)
        values.update(overrides)
        return argparse.Namespace(**values)

    def test_simulator_build_does_not_require_or_emit_signing_identity(self):
        config = json.loads((ROOT / "recipes" / "cloudplay" / "source.json").read_text())
        command = build_command("cloudplay", config, self.options())
        self.assertIn("CODE_SIGNING_ALLOWED=NO", command)
        self.assertIn("TVOS_DEPLOYMENT_TARGET=27.1", command)
        self.assertIn("ARCHS=arm64", command)
        self.assertFalse(any(value.startswith("DEVELOPMENT_TEAM=") for value in command))
        self.assertEqual(command[-1], "build")

    def test_signed_build_rejects_missing_identity_and_example_id(self):
        config = {"project": "Example.xcodeproj", "scheme": "Example"}
        with self.assertRaisesRegex(ValueError, "development team"):
            build_command("cloudplay", config, self.options(kind="device"))
        with self.assertRaisesRegex(ValueError, "example bundle ID"):
            build_command("cloudplay", config, self.options(
                kind="device", team="ABCDE12345", bundle_id="org.example.cloudplay"
            ))

    def test_install_is_not_permitted_for_unsigned_simulator(self):
        with self.assertRaisesRegex(ValueError, "only supported"):
            build_command("cloudplay", {}, self.options(install_to="local-device"))

    def test_noop_targets_iphone_and_keeps_distinct_child_bundle_ids(self):
        config = json.loads((ROOT / "recipes" / "noop" / "source.json").read_text())
        self.assertIn("generic/platform=iOS Simulator", build_command("noop", config, self.options()))
        command = build_command("noop", config, self.options(
            kind="device", team="ABCDE12345", bundle_id="com.example-user.noop"
        ))
        self.assertIn("generic/platform=iOS", command)
        self.assertIn("BUNDLE_ID_PREFIX=com.example-user", command)
        self.assertFalse(any(value.startswith("PRODUCT_BUNDLE_IDENTIFIER=") for value in command))

    def test_sideload_ipa_is_unsigned_release_and_ios_only(self):
        config = json.loads((ROOT / "recipes" / "noop" / "source.json").read_text())
        command = build_command("noop", config, self.options(kind="ipa"))
        self.assertIn("CODE_SIGNING_ALLOWED=NO", command)
        self.assertIn("Release", command)
        self.assertIn("generic/platform=iOS", command)
        self.assertFalse(any(value.startswith("DEVELOPMENT_TEAM=") for value in command))
        with self.assertRaisesRegex(ValueError, "only supported for iOS"):
            build_command("cloudplay", {"platform": "tvOS"}, self.options(kind="ipa"))

    def test_sideload_ipa_strips_watch_app_and_runs_preparation(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "source"
            (source / "Tools").mkdir(parents=True)
            script = source / "Tools" / "prepare-ios-sideload-app.sh"
            script.write_text('#!/bin/sh\ntouch "$1/prepared"\n')
            script.chmod(0o755)
            application = root / "Example.app"
            (application / "Watch" / "Companion.app").mkdir(parents=True)
            (application / "Info.plist").write_bytes(plistlib.dumps({"CFBundleName": "Example"}))
            with patch("package_app.ROOT", root):
                ipa = package_sideload_ipa(source, application, root / "out" / "Example.ipa")
            with zipfile.ZipFile(ipa) as archive:
                names = archive.namelist()
            self.assertIn("Payload/Example.app/prepared", names)
            self.assertFalse(any("/Watch/" in name for name in names))
            self.assertTrue((application / "Watch").is_dir())

    def test_packaging_selects_the_app_when_test_runners_also_exist(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            recipe = root / "recipes" / "cloudplay"
            recipe.mkdir(parents=True)
            (recipe / "source.json").write_text(json.dumps({
                "revision": "pinned", "workspace": "Example.xcworkspace",
                "scheme": "Example", "app_bundle": "Example.app",
            }))
            (recipe / "checksums.json").write_text("{}")
            source_git = root / ".build" / "sources" / "cloudplay" / ".git"
            source_git.mkdir(parents=True)
            (source_git / "recipe-fingerprint").write_text(recipe_fingerprint(recipe))
            products = root / ".build" / "derived" / "cloudplay" / "simulator" / "Build" / "Products" / "Debug-appletvsimulator"
            (products / "UITests-Runner.app").mkdir(parents=True)
            app = products / "Example.app"
            app.mkdir()
            with (app / "Info.plist").open("wb") as handle:
                plistlib.dump({"CFBundleName": "Example", "CFBundleShortVersionString": "1.0", "CFBundleVersion": "1"}, handle)
            output = io.StringIO()
            with patch.object(package_app, "ROOT", root), \
                 patch.object(package_app, "verified_files"), \
                 patch.object(package_app.subprocess, "check_output", return_value=b"pinned\n"), \
                 patch.object(package_app.subprocess, "run") as run, \
                 patch.object(sys, "argv", ["package_app.py", "--app", "cloudplay", "--kind", "simulator"]), \
                 patch("sys.stdout", output):
                package_app.main()
            self.assertIn(f"Built Example 1.0 (1): {app}", output.getvalue())
            self.assertEqual(run.call_args.args[0][-1], "build")


if __name__ == "__main__":
    unittest.main()
