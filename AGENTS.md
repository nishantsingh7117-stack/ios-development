# Apple app development and packaging

This repository stores reproducible source-change recipes, not personal device data.
Read `README.md` and the selected recipe before working.

## Agent and skills

Use the **Apple App Packager** agent in `.github/agents/`.
Its repository-local skills are in `.github/skills/`:

- `apple-app-packaging`: intake, pinned source preparation, signing and packaging.
- `tvos-remote-ui`: SwiftUI focus, controller discovery and layout validation.
- `apple-auth-safety`: device-code authentication, Keychain and sign-out lifetimes.
- `private-source-publishing`: content minimization, license checks and publishing.

Read only the skills relevant to the request. If the host offers additional
SwiftUI, Swift concurrency, accessibility, Swift Testing, Xcode or networking
skills, load the matching available skills through the host's supported mechanism.
Do not claim unavailable skills were loaded. Do not copy machine-specific skill
paths, install third-party skills silently, or apply Windows packaging workflows.

## Boundaries

- Prompt for the app, requested changes, target platform, output and validation.
  Signing team, bundle ID and device selection are local-only inputs.
- Preserve upstream licenses, notices and pinned revisions. Browser source has no
  explicit license; keep this repository as changes only, and do not redistribute
  its complete upstream source or binaries without permission.
- Keep secrets, live account data, bookmarks/history, account screenshots,
  device IDs, signing material, local filesystem paths and build output out of Git.
- Never ask for a Microsoft password, live token, device code, certificate or
  private key in chat. The account owner completes Microsoft device-code sign-in
  on the official Microsoft page.
- Use public platform APIs for new controller functionality. The legacy browser
  already uses private tvOS WebKit APIs and is local-development only.
- Do not embed Apple frameworks in an app. Link them through the SDK.
- No source change, remote publication or installation is successful until its
  exact output has been verified. A simulator cannot prove hardware pairing,
  WebRTC gameplay, streaming-site compatibility or removal of every advertisement.
- Do not auto-launch authenticated apps or inspect a user's session.
- Run the Python tests and privacy check before committing. Push only when asked.
  Do not force-push, uninstall an existing app, change repository visibility or
  distribute releases without explicit authorization.

## Updating recipes

Prepared source is under ignored `.build/sources/`. Edit and test there, then
capture changes against the pinned upstream revision using `tools/capture_sources.py`.
Existing overlays are protected from accidental replacement; after reviewing
changes, `--replace-reviewed` backs up the old recipe under ignored `.build/`
before replacing it. Update `checksums.json` whenever
a patch or overlay changes, and validate preparation in a fresh source tree.
Never commit the prepared checkout or its Git history.
