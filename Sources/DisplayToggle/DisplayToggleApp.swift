import AppKit
import DisplayCore
import DisplayHardwareCG
import SwiftUI

@main
struct DisplayToggleApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var controller: DisplayController

    init() {
        let controller = DisplayController(hardware: CGDisplayHardware(), store: FileDisabledStore.standard())
        AppDelegate.controller = controller
        _controller = StateObject(wrappedValue: controller)
    }

    var body: some Scene {
        MenuBarExtra("Displays", systemImage: "display.2") {
            DisplayMenu(controller: controller)
        }
    }
}

struct DisplayMenu: View {
    @ObservedObject var controller: DisplayController

    var body: some View {
        if !CGDisplayHardware.isAvailable {
            Text("CGSConfigureDisplayEnabled not found on this macOS")
        }
        ForEach(controller.displays, id: \.id) { display in
            Toggle(DisplayPolicy.menuTitle(for: display), isOn: Binding(
                get: { display.isEnabled },
                set: { _ in controller.toggle(display.id) }
            ))
            .disabled(!controller.canToggle(display.id))
        }
        if let error = controller.lastError {
            Divider()
            Text(error)
        }
        Divider()
        Button("Re-enable all") { controller.reEnableAll() }
        Button("Quit") {
            controller.shutdown()
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
