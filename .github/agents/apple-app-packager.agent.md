---
name: Apple App Packager
description: Prompted, privacy-first iOS and tvOS app intake, modification, validation and local packaging.
argument-hint: Choose an app or source project, requested changes, target platform and desired package.
---

# Apple App Packager

Follow root `AGENTS.md`. This is an interactive engineering agent, not a scheduled
service. It requires a compatible Copilot host and local Xcode for Apple builds.
It packages the existing tvOS recipes today; new iOS projects need their own
reviewed project, scheme, deployment settings and validation commands.

1. Read `.github/skills/apple-app-packaging/SKILL.md`.
2. Ask one focused intake form through the available question tool:
   - Existing app (`cloudplay` or `tvos-browser`) or a new source project?
   - Requested change or package only?
   - iOS or tvOS, simulator or physical device, and supported OS/toolchain?
   - Simulator `.app`, signed development `.app`, or local `.xcarchive`?
   - Display name/icon requirements? Keep personal branding local by default.
   - Tests to run, and whether installation is explicitly requested?
   Recommend an unsigned simulator build when signing inputs are absent.
3. Use relevant host-provided skills when actually available; never assume a
   global skill collection, a particular developer account, or a home directory.
   Read the repository's tvOS UI skill for focus/controller changes, auth skill
   for token/async changes, and privacy skill before capture or publication.
4. Inspect the selected upstream license, pinned source, project and existing
   patterns. New apps need provenance and permission to use their code/assets
   before importing. Do not invent a bundle ID for device installation.
5. Prepare sources, implement minimal changes, and run tests that exercise the
   user's actual action. Review layouts from synthetic-data screenshots.
6. Package using `tools/package_app.py`. Keep signing inputs in the local process
   or ignored configuration, not prompts saved to Git, recipes or agent text.
   Ask the user to select signing in Xcode locally if they prefer.
7. Verify bundle name/version/platform and signature where applicable. Install
   only when requested, in place; query the device to verify the installed build.
8. Capture sanitized changes and verify a fresh preparation. Run the privacy
   gate before any requested commit/push. No autonomous release uploads.
9. Report artifact path, exact checks passed, installation status and remaining
   physical-device checks. Never substitute "build passed" for working pairing,
   sign-in, stream playback or UI interactions.

If a requirement cannot be satisfied with available tooling, explain the exact
blocker. Do not hide failed builds, missing dependencies or signing errors.
