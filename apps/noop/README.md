# NOOP — offline WHOOP companion for iPhone

A personal build of [NOOP](https://github.com/ryanbr/noop), which reads a WHOOP
4.0/5.0 strap directly over Bluetooth. No WHOOP account, cloud or membership is
needed. The source is fetched from upstream and patched by the recipe in
[`recipes/noop/`](../../recipes/noop/); upstream code is not stored here.

| | |
|---|---|
| Upstream | `ryanbr/noop` at commit `2a1de7609843b095505274ad6fc811757210be80` |
| App | NOOP 12.1.0 (`NOOP.app`, Xcode scheme `NOOPiOS`) |
| Platform | iPhone (iOS) |
| Upstream licence | PolyForm Noncommercial 1.0.0. Personal, noncommercial use only |
| Install method | [SideStore](../sidestore/README.md) (refreshes on the phone) or Xcode |

## What this build adds

- **Recovery, Strain, Sleep and HRV** from upstream, computed on the device.
- **Apple Health, two-way.** Writes heart rate, HRV, resting HR, sleep and
  workouts, and reads data from other apps. Turn it on in
  **More → Data → Apple Health**, then tap **Sync now**.
- **Longevity dashboard** (**More → Longevity**): Fitness Age and Vitality.
  These are wellness estimates. They are not clinical results or copies of
  WHOOP's scores, and they need some history before a result appears.
- **Strava FIT export.** Open a workout, choose **Strava → Save FIT without
  location** (or **Export route** to include GPS), then upload the file at
  [strava.com/upload](https://www.strava.com/upload/select). This is a manual
  upload. Strava doesn't import third-party workouts through Apple Health.

Not included: WHOOP's regulated ECG/AFib screening and blood-pressure insights.
Don't rely on NOOP for those.

## Rebuild from scratch

Requirements: Apple Silicon Mac, Xcode, Python 3, Git and
[XcodeGen](https://github.com/yonaskolb/XcodeGen) on `PATH`
(`brew install xcodegen`).

```bash
# Unsigned IPA for SideStore/AltStore. Output: artifacts/noop/NOOP-<version>-SideStore.ipa
python3 tools/package_app.py --app noop --kind ipa

# Or a simulator build to check that it compiles
python3 tools/package_app.py --app noop --kind simulator
```

The first run clones upstream into `.build/sources/noop`, checks the pinned
commit, applies `recipes/noop/changes.patch` and checks `checksums.json`.
Preparation never overwrites an existing `.build/sources/noop`. Move that folder
aside if you need a clean tree.

The `ipa` build does the following:

- Builds Release with no signing.
- Removes the embedded Apple Watch app, because a free Apple ID can't sign it
  and SideStore would fail the install.
- Removes your Mac's home-folder path from the binaries and checks none remain.
- Applies upstream's sideload capability template (HealthKit and App Group).
- Zips and checks `Payload/NOOP.app`.

SideStore signs the IPA with your Apple ID when it installs it.

## Install

### Option A — SideStore (recommended, refresh on the phone)

Set up SideStore once by following [`apps/sidestore`](../sidestore/README.md).
Then:

1. If NOOP is already installed, back up its data first (**More → Backup & Sync**).
2. Copy the IPA to the iPhone. AirDrop often won't open `.ipa` files, so save
   it to **iCloud Drive** on the Mac and open it from the **Files** app on the
   iPhone. Tap the file once to download it before choosing it in SideStore.
3. On Wi-Fi with the local VPN on, open **SideStore → My Apps → +** and choose
   the IPA.
4. When asked about app extensions, choose **Keep extensions (register App ID
   for each)**. NOOP has one extension, its widget, so this uses 2 of the free
   account's 10 App IDs per week. Choose **Remove** only if that fails.
5. Keep any older Xcode-installed copy until the new one opens and Apple Health
   access works. The new copy may have its own empty data container. Restore
   your backup into it if needed.

### Option B — Xcode (needs the Mac every 7 days)

```bash
python3 tools/package_app.py --app noop --kind device \
  --allow-provisioning-updates --install-to <device-udid>
```

When prompted, enter your local team ID and a bundle ID ending in `.noop`.
These are never saved. A **free** Apple ID can't get the App Groups capability,
so widget/Watch data sharing is limited. If Xcode refuses the profile, remove
the App Group entitlements in the prepared tree only for that local build. Don't
capture that change into the recipe. An Xcode install can't be refreshed by
SideStore; only apps SideStore installed can be.

## First run

- Pair the strap from **Live**. It connects over **Bluetooth only**, not over
  the USB charger.
- Allow Bluetooth, Notifications and Apple Health access when asked.
- NOOP never asks you to sign in. The 7-day "re-sign" is Apple's free-account
  signing limit, not a NOOP login. See [SideStore](../sidestore/README.md).

## Updating the recipe

1. Edit and test in `.build/sources/noop`.
2. `python3 tools/capture_sources.py noop`. Add `--replace-reviewed` after
   reviewing changes.
3. Confirm `checksums.json` was updated. Move the old tree aside, then rebuild
   with `--kind ipa` to prove the recipe applies cleanly.
4. Keep upstream's `LICENSE`, `NOTICE`, `ATTRIBUTION.md` and the notice
   `Copyright 2026 NoopApp`.
