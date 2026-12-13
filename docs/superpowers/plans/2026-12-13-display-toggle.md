# Display Toggle Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A menu bar app (no Dock icon) that lists every display and switches each one on/off, without ever leaving the user with no active display.

**Architecture:** SwiftPM package with two targets. `DisplayCore` (library, no AppKit) holds the `Display` model, the pure safety policy and a `DisplayController` that drives a `DisplayHardware` protocol; it is unit-tested with a fake hardware. `DisplayToggle` (executable) holds the thin CoreGraphics/AppKit layer (`CGDisplayHardware`), signal handling and the SwiftUI `MenuBarExtra`.

**Tech Stack:** Swift 6.3, SwiftUI `MenuBarExtra`, CoreGraphics (+ private `CGSConfigureDisplayEnabled` via `dlsym`), Swift Testing. Toolchain: Xcode 27.2 via `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` (xcode-select points at CommandLineTools).

**Spec:** `docs/superpowers/specs/2026-12-13-display-toggle-design.md` (plus the owner's build brief: no watchdog in v1).

## Global Constraints

- Platform: macOS 26+ (the dev Mac runs 26.7.3; target is "macOS 27" per brief, so `.macOS(.v26)` floor).
- No Dock icon: `NSApp.setActivationPolicy(.accessory)` at launch; the `.app` bundle built by `scripts/build-app.sh` also sets `LSUIElement = true`.
- Menu: one row per display, title = display name, built-in suffixed `" (built-in)"`; then "Re-enable all"; then "Quit".
- Safety 1: never disable the last active display (row disabled, controller refuses).
- Safety 2: if no external display is online, the built-in display is re-enabled automatically.
- Safety 3: re-enable all on Quit, SIGTERM, SIGINT and at every launch.
- No watchdog process in v1; README states a hard crash is recovered by relaunching.
- Out of scope: App Store, signing/notarization, DDC, hotkeys, profiles, launch-at-login.
- Display changes use `CGCompleteDisplayConfiguration(_, .forSession)` so logout always restores displays.

## Review Focus

1. Disabled display vanishes from `CGGetOnlineDisplayList` (confirmed by the spike on macOS 26.7.3) → controller remembers ids it disabled, persisted through a `DisabledStore`, so "Re-enable all" and the next launch (even after a crash) still find them (tests: `rememberedDisabledDisplayIsReEnabled`, `launchReEnablesPersistedDisplays`).
2. Built-in disabled, external unplugged → built-in comes back without user action (test: `externalUnpluggedReEnablesBuiltin`).
3. Two externals, built-in off, one external unplugged → nothing changes (test: `oneOfTwoExternalsUnpluggedChangesNothing`).
4. Hardware call fails (CGError) → state is re-read, no crash, error surfaced in menu (test: `failedToggleKeepsStateAndReportsError`).
5. A previously disabled display that was unplugged while off is forgotten, not "re-enabled" forever (test: `unpluggedRememberedDisplayIsForgotten` — forgotten after it is absent from the online list *and* from the active list for one reconfiguration while we are not mid-toggle).

---

### Task 1: Package skeleton + `Display` model + policy

**Files:**
- Create: `Package.swift`, `Sources/DisplayCore/Display.swift`, `Sources/DisplayCore/DisplayPolicy.swift`
- Test: `Tests/DisplayCoreTests/DisplayPolicyTests.swift`

**Interfaces — Produces:**
- `public struct Display: Equatable, Sendable { public let id: UInt32; public var name: String; public let isBuiltin: Bool; public var isEnabled: Bool }`
- `public enum DisplayPolicy`
  - `static func canDisable(_ id: UInt32, in displays: [Display]) -> Bool` — false if `id` is the only enabled display.
  - `static func displaysToReEnable(afterReconfiguration displays: [Display]) -> [UInt32]` — built-in id if no external is present and built-in is disabled; additionally, if no display is enabled at all, the built-in id (else the first id).
  - `static func displaysToReEnableAll(_ displays: [Display]) -> [UInt32]` — ids of all disabled displays.
  - `static func menuTitle(for display: Display) -> String` — `name + " (built-in)"` for built-in.

- [ ] Step 1: tests `lastActiveCannotBeDisabled`, `nonLastActiveCanBeDisabled`, `alreadyDisabledCanBeReEnabled` (canDisable on a disabled id is irrelevant; toggling *on* is always allowed — controller checks), `externalUnpluggedReEnablesBuiltin` (`[builtin off]` → `[builtinID]`), `oneOfTwoExternalsUnpluggedChangesNothing` (`[builtin off, ext on]` → `[]`), `noEnabledDisplayReEnablesBuiltin` (`[builtin off, ext off]` → `[builtinID]`), `reEnableAllListsDisabled`, `builtinTitleHasSuffix` (`"Color LCD (built-in)"`).
- [ ] Step 2: `swift test` → fails (symbols missing).
- [ ] Step 3: implement.
- [ ] Step 4: `swift test` → pass. Commit.

### Task 2: `DisplayController` over a `DisplayHardware` protocol

**Files:**
- Create: `Sources/DisplayCore/DisplayHardware.swift`, `Sources/DisplayCore/DisplayController.swift`
- Test: `Tests/DisplayCoreTests/DisplayControllerTests.swift` (with `FakeHardware`)

**Interfaces — Consumes:** Task 1. **Produces:**
- `public protocol DisplayHardware: AnyObject { func onlineDisplays() -> [Display]; func setEnabled(_ id: UInt32, _ enabled: Bool) -> Bool }` (true = success)
- `public protocol DisabledStore: AnyObject { func load() -> [Display]; func save(_ displays: [Display]) }` (app uses a JSON file in Application Support; tests use an in-memory store)
- `@MainActor public final class DisplayController: ObservableObject`
  - `@Published public private(set) var displays: [Display]`, `@Published public private(set) var lastError: String?`
  - `init(hardware: DisplayHardware, store: DisabledStore)`
  - `func launch()` — re-enable all, then refresh. (Safety 3)
  - `func toggle(_ id: UInt32)` — refuse disabling if `!canDisable`; else call hardware, refresh; on failure set `lastError`.
  - `func reEnableAll()`
  - `func handleReconfiguration()` — refresh, then enable `displaysToReEnable(afterReconfiguration:)`. (Safety 2)
  - `func shutdown()` — re-enable all (Quit/signals).
  - Remembers ids it disabled (`disabledByUs: Set<UInt32>` with names); `displays` = online list merged with remembered disabled ones not in it (Review Focus 1). A remembered id is dropped once `setEnabled(id, true)` fails after it is absent from the online list (Review Focus 5).

- [ ] Step 1: tests `launchReEnablesEverything`, `launchReEnablesPersistedDisplays`, `toggleRefusesLastActive`, `toggleDisablesAndRefreshes`, `rememberedDisabledDisplayIsReEnabled`, `externalUnpluggedReEnablesBuiltin` (controller-level), `failedToggleKeepsStateAndReportsError`, `unpluggedRememberedDisplayIsForgotten`, `shutdownReEnablesAll`.
- [ ] Step 2: `swift test` → fail. Step 3: implement. Step 4: pass. Commit.

### Task 3: CoreGraphics hardware layer + app

**Files:**
- Create: `Sources/DisplayToggle/CGDisplayHardware.swift`, `Sources/DisplayToggle/DisplayToggleApp.swift`, `Sources/DisplayToggle/SignalHandling.swift`, `scripts/build-app.sh`

- `CGDisplayHardware: DisplayHardware` — `CGGetOnlineDisplayList` + `CGGetActiveDisplayList` (enabled = active), `CGDisplayIsBuiltin`, names from `NSScreen.screens` (`localizedName`, keyed by `NSScreenNumber`) cached by id, fallback `"Display \(id)"`; `setEnabled` via `dlsym(RTLD_DEFAULT,"CGSConfigureDisplayEnabled")` inside Begin/Complete(`.forSession`).
- `CGDisplayRegisterReconfigurationCallback` → hop to main actor → `controller.handleReconfiguration()` (only on `.beginConfigurationFlag` cleared events, debounced 0.5 s).
- SIGINT/SIGTERM via `DispatchSource.makeSignalSource` (signal ignored with `SIG_IGN` first) → `controller.shutdown()` → `exit(0)`. `applicationWillTerminate` → `shutdown()`.
- `MenuBarExtra("Displays", systemImage: "display.2")` with `Toggle` per display (`.disabled(!canDisable && isEnabled)`), divider, "Re-enable all", "Quit" (`shutdown()` then `NSApp.terminate`).
- `scripts/build-app.sh` — `swift build -c release`, wraps binary into `build/DisplayToggle.app` with `Info.plist` (`LSUIElement` true), ad-hoc `codesign -s -`.

- [ ] Step 1: `swift build` clean. Step 2: `swift run DisplayToggle`, menu shows both displays (non-destructive check). Commit.

### Task 4: Hardware verification (tell owner first) + README

- [ ] Toggle external off/on from menu; Re-enable all; Ctrl-C while external is off; `kill -TERM` while off; relaunch after `kill -9` while off. Built-in off/on only if owner agrees. Record results.
- [ ] README: build/run (`swift run DisplayToggle` or `scripts/build-app.sh && open build/DisplayToggle.app`), safety rules, limits (private API, no watchdog — crash → relaunch or log out, macOS version tested). Commit, push branch.
