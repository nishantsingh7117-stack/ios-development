---
name: apple-app-packaging
description: Prompt for an iOS/tvOS app packaging request, prepare pinned source, validate, and produce a local app or archive.
---

# Apple app packaging

## Intake and prerequisites

Collect the app/source, requested changes, platform, output kind, display name,
version, and whether installation is requested. Existing recipes target tvOS on
Apple Silicon macOS with a compatible Xcode SDK and Python 3. Simulator builds
need no paid signing identity. Physical devices need developer mode, pairing and
a valid local Apple signing configuration. Never collect account passwords or
certificates in chat or commit team/device identifiers.

Inspect `xcodebuild -version`, selected SDKs and `xcodebuild -list` for the chosen
project. Use matching host SwiftUI/concurrency/accessibility/testing/Xcode skills
if available. Do not install missing dependencies until a real missing-tool error
or an explicit dependency change calls for them.

## Existing recipes

```bash
python3 tools/prepare_sources.py cloudplay
python3 tools/package_app.py --app cloudplay --kind simulator
python3 tools/package_app.py --app tvos-browser --kind simulator
```

Running `python3 tools/package_app.py` prompts for app and output kind. Source is
prepared automatically when absent. Never overwrite an existing prepared tree:
it can contain unexported work. A changed recipe requires a fresh preparation;
the packager rejects stale recipe fingerprints.

For signed development packaging, supply `APPLE_DEVELOPMENT_TEAM` and
`APP_BUNDLE_ID` only in the local process, or answer the local terminal prompts:

```bash
python3 tools/package_app.py --app cloudplay --kind device
python3 tools/package_app.py --app cloudplay --kind archive
```

Use `--allow-provisioning-updates` only if the user approves Xcode provisioning
management. `--install-to` is for an explicitly selected physical device and a
signed development build. Archives stay local; there is no automatic IPA export,
TestFlight submission, App Store publishing or GitHub binary upload.

## Platform constraints learned

- Keep the cloud gaming client separate from the browser. tvOS browser WebKit
  does not establish that Xbox's required WebRTC capabilities are available.
  The gaming recipe ships upstream's tvOS WebRTC slices and uses device-code
  authentication rather than an embedded sign-in page.
- CloudPlay needs a tvOS 27.1 build-target override with the tested newer SDK
  because of MetalFX availability. This is explicit in the recipe; do not lower
  targets, weaken concurrency checks or hide availability errors.
- Never copy SDK UIKit/Foundation frameworks into the app. A prior browser
  install failed because it embedded system frameworks.
- The browser uses unsupported/private tvOS APIs. Limit it to permitted local
  development. Never claim App Store eligibility or silently bypass signing,
  device trust, permissions, service access controls or DRM.
- Ad blocking reduces known requests, overlays and cross-site hijacks; it cannot
  guarantee zero ads or working playback on every streaming site.

## Validation and capture

Run Python tests and privacy checks, then app-specific tests. For example, from
the prepared gaming source, substituting a currently available simulator:

```bash
xcodebuild -workspace Stratix.xcworkspace -scheme Stratix-Debug \
  -destination 'platform=tvOS Simulator,name=Apple TV' \
  -only-testing:StratixUITests/ShellCheckpointRouteBehaviorUITests/testControllerConnectionIsAvailableInBasicSettings \
  -only-testing:StratixUITests/ShellCheckpointRouteBehaviorUITests/testSettingsCategoriesAndConsolesRemainNavigable test
```

Discover the actual simulator name rather than assuming this example exists.
For auth changes run the focused `SessionControllerTests` and
`MicrosoftAuthServiceTests` package suites. For new apps discover their real test
targets and package dependencies rather than copying these scheme names.

Read Info.plist from the built `.app`, verify device signatures with
`codesign --verify --deep --strict`, and confirm the installed bundle version via
`devicectl` if installation was requested. Do not uninstall to make an update
work. Capture only reviewed source modifications; confirm every patch applies to
the pinned base in a fresh tree. Preserve upstream licenses and notices.
