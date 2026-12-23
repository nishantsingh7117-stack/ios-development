---
name: tvos-remote-ui
description: Fix and validate tvOS remote focus, settings selection, controller discovery and non-overlapping layouts.
---

# tvOS remote UI and controller connections

Read the relevant SwiftUI and accessibility host skills if available. Inspect
the shell, route spacing, focus ownership and reusable controls before editing.

## Focus and selection

Treat focus, selection and activation as distinct states. A button can exist and
be enabled but still be unreachable. Test the actual remote path:

1. Open Settings with Play/Pause using synthetic data, not a live account.
2. Move to Controller; assert both focus and selected-category state.
3. Press Right; assert Connect Controller has focus.
4. Press Select; assert discovery starts and the label becomes Stop Searching.
5. Press Select again; assert cancellation restores Connect Controller.
6. Move Down, toggle a setting and assert its value changes, then restore it.
7. Move Up and Left; assert focus returns to Controller, not the main rail.

Use separate `.focusSection()` regions for sidebar and content. Assign default
focus at the container level, not repeatedly on every category. When settings
follow category focus, update selection only for a non-nil focused category.
On sidebar re-entry (focus changes from nil to a category), restore the selected
category before accepting ordinary up/down category changes. Native focus can
choose Overview solely because it is horizontally aligned with a top-of-pane
button. Ancestor move handlers and one-shot focus assignments do not reliably
override a successful native move. Do not globally consume Left: sliders need it.
Repeat the connection navigation regression on fresh state, not just once.
Track every sidebar focus target, including Basic/Advanced and Sign Out. Otherwise
moving from a sidebar action back to a category looks like content re-entry and
incorrectly restores an older category instead of allowing normal navigation.

## Layout

Reserve leading space for the collapsed main navigation rail on Settings,
Profile and Consoles. Keep Home's intentional edge-to-edge presentation.
Use the production layout policy in the deterministic UI harness so geometry
tests do not pass against a different implementation.

Make long category titles wrap; scroll the sidebar for Advanced options. Give
unlabeled toggles meaningful accessibility labels. Capture screenshots for
basic/advanced categories and Consoles, then inspect them. Assert measurable
separation between the main rail and selected category/content, not merely that
the app remains running. Check focus ring clipping and both selected and focused
states at relevant TV text sizes.

## Controller discovery

Use public GameController APIs:
`GCController.startWirelessControllerDiscovery(completionHandler:)`,
`stopWirelessControllerDiscovery()`, and connect/disconnect notifications.
Count compatible `extendedGamepad` devices, not the Siri Remote. Refresh status
on foreground entry. Stop discovery on cancellation, connection, pane exit and
backgrounding. Guard stale completion callbacks with a discovery identity.

Provide the truthful fallback: **Apple TV Settings > Remotes and Devices >
Bluetooth**. On Xbox controllers, hold Pair until the Xbox light flashes.
Do not implement private Settings URLs or claim that a simulator proves actual
Bluetooth pairing or controller behavior during a streamed game.
