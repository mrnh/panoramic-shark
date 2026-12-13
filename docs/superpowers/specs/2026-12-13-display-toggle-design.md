# Display Toggle menu bar app: design

## Intent
Personal macOS 27 menu bar app to switch individual displays (internal and external) on/off without unplugging them (e.g. turn off the laptop panel when docked). Owner is the only user.

## Goals
- Menu bar icon, no Dock icon.
- Menu lists every display by name; internal one marked "(built-in)"; one toggle per display.
- Live-updates when displays are plugged in/out.
- "Re-enable all" menu item.

## Non-goals
App Store, notarization/signing beyond local use, DDC/hardware power-off, hotkeys, per-display profiles, launch-at-login (possible later).

## Anti-goals
Any state where the user is left with no active display.

## Constraints
- No public API exists; use private CoreGraphics `CGSConfigureDisplayEnabled`. Accepted risk: may break on OS updates.
- Dev/test only possible on the user's Mac (this repo is authored from a Linux cloud container, so code is unverified until built on the Mac).

## Safety rules
1. Never disable the last active display (toggle refused/greyed out).
2. If all external displays disconnect, the built-in display is re-enabled automatically (display reconfiguration callback).
3. On quit, re-enable all displays; also on SIGTERM/SIGINT and via a small watchdog on next launch (re-enable everything at startup).
Note: a hard crash (SIGKILL) cannot run handlers; startup re-enable and a separate recovery path are the fallback. Open item for implementation: consider a tiny helper/launchd watchdog.

## Approaches considered
1. **Swift + SwiftUI `MenuBarExtra` + private `CGSConfigureDisplayEnabled` (chosen).** Real on/off; private API risk.
2. Mirroring/dimming via public APIs: stable, but doesn't truly turn screens off.
3. Shell out to `displayplacer`/BetterDisplay: extra dependency, less control over safety rules.

## Decisions (user-approved)
Swift/SwiftUI, private API, GitHub repo only (no releases needed), safety rules above.

## Left to the builder
Project layout (Swift Package vs Xcode project; suggest SwiftPM + bridging for the private symbol via `dlsym`/`@_silgen_name`), display naming (`NSScreen.localizedName`), enumeration of disabled displays (they vanish from `NSScreen`; use `CGGetOnlineDisplayList`), persistence (none needed), unit tests for the safety logic (pure function over a display list).
