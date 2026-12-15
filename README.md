# DisplayToggle

A tiny personal macOS menu bar app that turns individual displays (built-in and external) on and off without unplugging them, e.g. to switch off the MacBook panel while docked.

Design: [docs/superpowers/specs/2026-12-13-display-toggle-design.md](docs/superpowers/specs/2026-12-13-display-toggle-design.md) · Plan: [docs/superpowers/plans/2026-12-13-display-toggle.md](docs/superpowers/plans/2026-12-13-display-toggle.md)

## Build and run

Needs Xcode 27 (or a Swift 6.2+ toolchain with the macOS 26+ SDK). If `xcode-select -p` points at the Command Line Tools, prefix commands with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` (the build script does this for you).

Run it straight from the package (Ctrl-C quits and turns every display back on):

```bash
swift run DisplayToggle
```

Or build a proper `.app` (no Dock icon via `LSUIElement`, ad-hoc signed for local use) and open it:

```bash
./scripts/build-app.sh && open build/DisplayToggle.app
```

To keep it, install it to `/Applications` (this quits a running copy first) and start it from there:

```bash
./scripts/build-app.sh --install && open /Applications/DisplayToggle.app
```

Run the tests:

```bash
swift test
```

## Using it

Click the shark fin in the menu bar. Every display is listed by name, the internal one marked "(built-in)", each with a checkmark toggle. Below them: "Rename…", "Re-enable all", "Launch at login" and "Quit".

"Launch at login" registers the app as a login item (`SMAppService.mainApp`), so it starts by itself after a reboot or login. It only works when the app was started as `DisplayToggle.app`; under `swift run` the row is greyed out. Install to `/Applications` first, so the login item points at a copy that stays put. If macOS asks for approval, the menu shows "Open Login Items Settings…". You can also check or remove it in System Settings → General → Login Items.

"Rename…" gives a display an alias that is shown in this menu only (leave it empty to go back to the system name). Aliases are saved in `~/Library/Application Support/DisplayToggle/aliases.json`, keyed by the monitor's vendor, model and serial number, so they survive replugging and restarts.

## Safety rules

1. The last active display can't be turned off (its toggle is greyed out).
2. When no external display is connected any more, the built-in display is turned back on automatically.
3. All displays are turned back on when you Quit, on SIGTERM/SIGINT, and at every launch.

Display changes are made "for this session" only, so logging out (or restarting) always brings every display back.

## How it works

- Icons: `Assets/shark-fin-source.png` is the artwork. `python3 scripts/make-icons.py` (needs Pillow) regenerates the menu bar template image (`Sources/DisplayToggle/MenuBarIconData.swift`, 1x and 2x; a simplified one-wave, mirrored version, because the thin waves blur on 1x screens) and `Assets/AppIcon.icns`, which `build-app.sh` puts into the app.

- `Sources/DisplayCore`: the pure safety policy (`DisplayPolicy`), the `DisplayController` that applies it, and a small JSON store. Fully unit-tested with a fake display layer (`Tests/DisplayCoreTests`).
- `Sources/DisplayHardwareCG`: the thin hardware layer. It lists displays with `CGGetOnlineDisplayList`/`CGGetActiveDisplayList`, names them with `NSScreen.localizedName`, and switches them with the private CoreGraphics call `CGSConfigureDisplayEnabled`, loaded at runtime with `dlsym`.
- `Sources/DisplayToggle`: the SwiftUI `MenuBarExtra` app, signal handling and the `CGDisplayRegisterReconfigurationCallback` hook that refreshes the menu when displays are plugged in or out.
- `Sources/hwcheck`: a scripted check against the real hardware that uses the same controller and hardware code as the menu, and refuses to ever turn off the built-in display:
  `swift run hwcheck list`, `swift run hwcheck cycle <id>`, `swift run hwcheck crash <id>`.

A turned-off display disappears from macOS's own display lists (verified on macOS 26.7.3), so the app remembers which displays it turned off in `~/Library/Application Support/DisplayToggle/disabled-displays.json`. That is how "Re-enable all" and the next launch find them again, even after a crash.

## Known limitations

- **Spotlight workaround.** On macOS 27, after a display is switched on or off this way, Spotlight (and its app launcher) can keep the old screen layout and open off-screen. The app therefore restarts the "Siri AI" process (`com.apple.campo`, which hosts Spotlight's panel) about a second after each switch it makes; it relaunches by itself. A Siri conversation open at that moment is closed. Asking macOS to re-scan displays (`SLSDetectDisplays`) did not help.
- **Private API.** `CGSConfigureDisplayEnabled` is undocumented and can break with any macOS update. If it disappears, the menu says so and toggling does nothing.
- **No watchdog.** A hard crash or `kill -9` can't run any cleanup. Recovery: launch the app again (it turns everything back on at startup), unplug and replug the display, or log out. If the built-in display is the one that is off and the app is gone, plug in or wake an external display, or log out.
- Tested on one MacBook Pro (M1 Pro) with one external display, on macOS 26.7.3 (all display features) and macOS 27.2.1 (launch at login, and the private display call still loads). Not tested with several external displays or with mirroring.
- Rebuilding with `--install` replaces the app in place, so the login item keeps working; building only into `build/` while the login item points at `/Applications` means login starts the older installed copy.
- When the last real display goes away, macOS adds a hidden stand-in display (vendor `unkn`, model `virt`). The app ignores it; if a future macOS changes how that stand-in looks, rule 2 could stop working.
- Two identical monitors that report the same serial number (some report 0) share one alias.
- Displays that were never shown to the app while on are named "Display <id>" until they're on.
- Out of scope: App Store, signing/notarization, DDC power-off, hotkeys, profiles.
