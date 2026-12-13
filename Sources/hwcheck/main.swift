// Scripted real-hardware check that drives the same DisplayController and
// CGDisplayHardware the menu uses. It refuses to ever turn off the built-in display.
//
//   swift run hwcheck list
//   swift run hwcheck cycle <id>   off, check, "Re-enable all", check
//   swift run hwcheck crash <id>   off, then exit WITHOUT restoring (simulates a crash;
//                                  launching DisplayToggle afterwards must restore it)
import DisplayCore
import DisplayHardwareCG
import Foundation

@MainActor final class NeverDisableBuiltin: DisplayHardware {
    let inner = CGDisplayHardware()
    func onlineDisplays() -> [Display] { inner.onlineDisplays() }
    func setEnabled(_ id: UInt32, _ enabled: Bool) -> Bool {
        if !enabled, inner.onlineDisplays().contains(where: { $0.id == id && $0.isBuiltin }) {
            print("GUARD: refusing to turn off the built-in display"); exit(3)
        }
        return inner.setEnabled(id, enabled)
    }
}

@MainActor func settle(_ c: DisplayController) {
    RunLoop.main.run(until: Date().addingTimeInterval(3))
    c.handleReconfiguration()
}

@MainActor func show(_ label: String, _ c: DisplayController) {
    print("--- \(label)")
    for d in c.displays {
        print("  [\(d.isEnabled ? "on " : "off")] \(d.id) \(DisplayPolicy.menuTitle(for: d)) canToggle=\(c.canToggle(d.id))")
    }
    if let e = c.lastError { print("  lastError: \(e)") }
    print("  store: \(FileDisabledStore.standard().load().map(\.id))")
}

@MainActor func check(_ ok: Bool, _ what: String) {
    print(ok ? "PASS \(what)" : "FAIL \(what)")
    if !ok { failures += 1 }
}
var failures = 0

guard CGDisplayHardware.isAvailable else { print("CGSConfigureDisplayEnabled not available"); exit(2) }
let args = CommandLine.arguments
let controller = DisplayController(hardware: NeverDisableBuiltin(), store: FileDisabledStore.standard())

switch args.dropFirst().first {
case "list":
    controller.launch()
    show("displays", controller)
case "cycle":
    let id = UInt32(args[2])!
    controller.launch()
    show("start", controller)
    controller.toggle(id); settle(controller)
    show("after toggle off", controller)
    check(controller.displays.first { $0.id == id }?.isEnabled == false, "display \(id) listed as off")
    check(FileDisabledStore.standard().load().map(\.id) == [id], "display \(id) persisted")
    check(controller.displays.filter(\.isEnabled).count >= 1, "at least one display on")
    if let other = controller.displays.first(where: { $0.isEnabled && $0.id != id }),
       controller.displays.filter(\.isEnabled).count == 1 {
        check(!controller.canToggle(other.id), "last active display \(other.id) cannot be toggled")
    }
    controller.reEnableAll(); settle(controller)
    show("after Re-enable all", controller)
    check(controller.displays.allSatisfy(\.isEnabled), "all displays on")
    check(FileDisabledStore.standard().load().isEmpty, "store empty")
    exit(failures == 0 ? 0 : 1)
case "crash":
    let id = UInt32(args[2])!
    controller.launch()
    controller.toggle(id); settle(controller)
    show("off, now exiting without restoring", controller)
    exit(0)
default:
    print("usage: hwcheck list | cycle <id> | crash <id>")
}
