# SideStore — refresh sideloaded apps from the iPhone

[SideStore](https://sidestore.io) installs and refreshes apps signed with a
**free Apple ID** from the iPhone itself, so the Mac is only needed once. It
manages [NOOP](../noop/README.md) here.

Nothing from SideStore is stored or built in this repository. It's installed
with the third-party Mac tool [iloader](https://github.com/nab138/iloader).
This guide records a setup that worked.

| | |
|---|---|
| Tested build | SideStore `0.7.0-20260911.328+6032424a` (Stable) |
| Installer | iloader 2.4.5 for macOS |
| Local VPN | WireGuard (LocalDevVPN was unavailable in the App Store) |
| Licence | SideStore is AGPL-3.0; not redistributed here |

## What it does and doesn't do

- Apple signs free-Apple-ID apps for **7 days**. SideStore doesn't change that
  limit. It lets you renew it on the phone over Wi-Fi without the Mac.
- Tapping the days badge resets it to a fresh **7 days**. Seeing "7" again after
  a refresh means the refresh worked.
- SideStore can refresh only apps **it installed**. Apps installed from Xcode
  still need the Mac.
- Free Apple ID limits: 3 active sideloaded apps (SideStore counts as one), and
  10 new App IDs per 7 days.
- If SideStore itself expires, it can't refresh anything. Reinstall it from the
  Mac with iloader; refreshing before expiry avoids this.

## One-time setup (Mac + iPhone over USB)

1. **iPhone:** turn on **Settings → Privacy & Security → Developer Mode** and
   restart when asked.
2. **Mac:** install iloader from its
   [releases](https://github.com/nab138/iloader/releases). Check that it's
   signed and notarised before opening it.
3. Plug in and unlock the iPhone. Tap **Trust** if asked.
4. In iloader, sign in with your Apple Account. Sign in only in the app itself;
   never put your password or codes anywhere else. Select the iPhone, then click
   **SideStore (Stable)**.
5. **iPhone:** **Settings → General → VPN & Device Management** → your Apple
   ID under *Developer App* → **Trust**. This entry is the developer-app trust
   setting, not a VPN.
6. **Pairing file:** in iloader, **Manage Pairing File** → **Place** next to
   SideStore. Without this, SideStore says *"could not determine this device's
   UDID"*. Don't share or commit the pairing file; it gives access to the
   phone.

## Local VPN (WireGuard)

SideStore talks to the phone through a local VPN that never leaves the device.
SideStore's docs name **LocalDevVPN**, but it has been removed from some App
Stores. Use WireGuard instead:

1. Install [WireGuard](https://apps.apple.com/app/wireguard/id1441195209).
2. In **SideStore → Settings → User Customizations**, turn on **EMProxy
   (WireGuard) Server** and restart SideStore when asked. EMProxy is built into
   SideStore; there's nothing separate to download.
3. Use **Export WireGuard Config** in the same screen and import it in
   WireGuard.
4. To refresh, connect to Wi-Fi and turn on the SideStore tunnel in WireGuard.

## Sign in on the phone

Open SideStore and sign in with the same Apple ID used in iloader.

## Refresh routine

On Wi-Fi with the WireGuard tunnel on, open **SideStore → My Apps** and tap the
days badge on **SideStore** and **NOOP** every few days. Do it well before
either reaches 0.

## Troubleshooting

| Symptom | Fix |
|---|---|
| *"…IP is not reachable"* even though the VPN is up | Force-close SideStore (swipe it away), reopen it, and try again. Make sure EMProxy is enabled. If it still fails, restart the iPhone and reconnect the tunnel. |
| Apple ID sign-in fails with an MFA/2FA error, or -22410/401/503 | Close SideStore, reopen it on Wi-Fi with the tunnel on, and enter the 6-digit code **immediately** without switching apps. If it still fails: **User Customizations** → turn off **On-Device Anisette**, pick another anisette server (e.g. `mac-ani.jkcoxson.com`), open **Anisette Client Configuration → Remote server sync → Save as Overrides**, then **Reset adi.pb** with **Keep header** ticked. |
| Apple shows a sign-in from a "MacBook Pro" | That's SideStore's anisette identity. Allow it, and don't remove that device from your Apple ID or SideStore will be signed out. |
| *"SideStore could not determine this device's UDID"* | Place the pairing file again from iloader (setup step 6). In **SideStore → Settings → Pairing File Management**, long-press the new file → **Set as Preferred**. Toggle the VPN off and on, and reopen SideStore. Last resort: **Reset Location & Privacy** on the iPhone, re-trust the Mac, and place the file again. |
| AirDropped `.ipa` can't be found | Put it in iCloud Drive on the Mac and open it from the iPhone's **Files** app instead. |
| Asked what to do with app extensions | **Keep extensions (register App ID for each)**. |
| Two phones with the same name in iloader/Xcode | Pick the one that's connected over USB. The pairing file is specific to each device. |

## Reinstall from nothing

1. Repeat **One-time setup** and **Local VPN**, then sign in on the phone.
2. Refresh SideStore once to confirm it works.
3. Build and install NOOP following [apps/noop](../noop/README.md#option-a--sidestore-recommended-refresh-on-the-phone).
