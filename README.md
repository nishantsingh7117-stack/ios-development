# iOS Development

Privacy-first Apple app development recipes and a prompted Copilot packaging
agent. The recipes target **Apple TV (tvOS)** and **iPhone (iOS)**.

## Included work

- **CloudPlay:** a neutral-branded Stratix derivative for Xbox cloud gaming,
  gaming artwork, Controller in Basic settings and the in-game Guide, controller
  discovery/cancellation/status, remote focus repairs, scrollable settings and
  protected sidebar spacing. Includes cancellation-safe sign-out, checked
  Keychain deletion, cleanup retry protection and auth-error body redaction.
- **tvOS Browser:** Home bookmarks, unified address/search entry, built-in
  network/content blocking, overlay removal, site-lock redirect protection and
  navigation/install fixes. These are best-effort protections, not a guarantee
  of zero advertisements or playback on every website. Repository bookmark
  defaults are neutral examples, not a copy of personal browsing preferences.
- **NOOP for iPhone** ([guide](apps/noop/README.md)): offline WHOOP 4.0/5.0
  companion with two-way Apple Health integration and opt-in, per-workout FIT
  export for Strava. Retains upstream recovery, strain, sleep and HRV, with a
  dedicated Longevity dashboard for Fitness Age and Vitality.
- **SideStore for iPhone** ([guide](apps/sidestore/README.md)): setup and
  troubleshooting notes for refreshing NOOP on the phone. SideStore itself is
  installed with iloader and is not stored here.
- **Apple App Packager:** reusable intake prompts and four repository-local
  skills covering packaging, tvOS/controller UI, authentication and private
  publishing.

This is a **source-recipe repository**: pinned upstream commits, textual changes
and added source/artwork are versioned. Complete upstream source and dependencies
are fetched into ignored `.build/sources/` when needed. No original Git history,
personal branding, team IDs, account data, device IDs or signing material is
intentionally included. Personal installed copies remain separate.

## Start the agent

Open this repository in a compatible VS Code/Copilot host. Select **Apple App
Packager** from the agent selector, or run the `/package-app` prompt. For example:

> Package the cloud gaming app for the Apple TV simulator. Ask for the details,
> validate remote navigation, and do not install or publish anything.

The agent asks which app, requested changes, target platform and output to use.
It loads the relevant repository skills and matching host skills when available.
It is not a background service, cannot bypass approvals and does not provide
Apple credentials or a Copilot subscription.

## Local packaging

Requirements: Apple Silicon macOS, Git, Python 3 and a selected compatible Xcode
installation. The cloud gaming recipe was validated with a newer tvOS SDK and
an explicit tvOS 27.1 build target; its bundled upstream WebRTC supports arm64
device/simulator. No signing credentials are needed for simulator builds.

```bash
python3 tools/package_app.py
# Or provide noninteractive choices:
python3 tools/package_app.py --app cloudplay --kind simulator
python3 tools/package_app.py --app tvos-browser --kind simulator
# Install XcodeGen locally first (NOOP needs it to generate the project).
python3 tools/package_app.py --app noop --kind simulator
```

For a signed development `.app` or local `.xcarchive`, use `--kind device` or
`--kind archive`. For iOS recipes, `--kind ipa` writes an unsigned
`artifacts/<app>/<App>-<version>-SideStore.ipa` for SideStore/AltStore to sign.
For signed kinds, the terminal prompts for a local development team and unique
bundle ID; alternatively use `APPLE_DEVELOPMENT_TEAM` and `APP_BUNDLE_ID` in the
local process. Do not commit these inputs. Provisioning updates require the
explicit `--allow-provisioning-updates` flag. Installation requires an explicit
`--install-to` device identifier with a device build.

Builds go to ignored `.build/derived/`; archives go to ignored `artifacts/`.
The tool reads the actual built bundle metadata, verifies signed outputs and,
when requested, installs in place and queries the installed bundle version.
An archive is not an exported IPA or an App Store submission.

### iPhone apps

Each iPhone app has its own guide covering features, rebuilding, installation
and troubleshooting:

- [NOOP](apps/noop/README.md): offline WHOOP companion with Apple Health,
  Longevity and Strava FIT export. Build an unsigned SideStore IPA with
  `python3 tools/package_app.py --app noop --kind ipa`.
- [SideStore](apps/sidestore/README.md): one-time Mac setup with iloader, then
  refresh NOOP every 7 days from the iPhone over Wi-Fi with a local VPN.

## Validation

```bash
python3 -m unittest discover -s tests -v
python3 tools/check_privacy.py
git diff --check
```

The privacy gate checks tracked and publishable untracked files without
printing sensitive values. Pattern checks supplement manual review; they are
not proof that every possible secret or personal fact is absent.

For app validation, use the commands and constraints in the packaging skill.
Controller tests must move focus, start/stop discovery, toggle a setting and
return to the sidebar. Layout tests check rail/content separation and Advanced
category visibility. Actual Bluetooth pairing and gameplay require hardware.
Do not use a live Microsoft account to run synthetic UI tests.

## Source updates and licensing

Recipes record their upstream URL, exact commit and build settings in
`recipes/*/source.json`. `changes.patch`, `overlay/` and `checksums.json` capture
the modifications; preparation verifies their integrity and refuses to overwrite
an existing source tree. The packager rejects stale preparation fingerprints.

Edit/test a prepared tree, then capture against its pinned upstream revision.
The capture tool refuses to overwrite overlays unless `--replace-reviewed` is
explicitly supplied; that option first saves an ignored local backup. Normalize personal display names using
the local `--private-brand` flag. Run a fresh preparation/build after changing
recipes. Future pushes require an explicit Git commit and push; no continuous
sync or unattended packaging has been enabled.

- [Stratix upstream](https://github.com/nafields/stratix) is GPL-3.0. Preserve its
  LICENSE and source/dependency copyright notices. Changes to that component
  remain subject to its license; upstream's WebRTC dependencies have their own
  notices and build scripts.
- [tvOS Browser upstream](https://github.com/jvanakker/tvOSBrowser) has no explicit
  license detected in the pinned source. Only development changes are stored
  here, not a relicensed full copy. Resolve redistribution permission before
  sharing complete source or binaries. It uses private tvOS APIs; no App Store
  or TestFlight distribution is provided or represented as supported.
- [NOOP upstream](https://github.com/ryanbr/noop) is PolyForm Noncommercial 1.0.0.
  Keep its `LICENSE`, `NOTICE`, `ATTRIBUTION.md`, and required notice
  `Copyright 2026 NoopApp`. This recipe is for personal, noncommercial use.
- This is a personal repository. Original tooling, agent instructions, skills
  and guides are all rights reserved (see `LICENSE`). That notice does not
  cover upstream code or dependencies, which keep their own licences.
