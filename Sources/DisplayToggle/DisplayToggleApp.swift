import AppKit
import DisplayCore
import DisplayHardwareCG
import SwiftUI

@main
struct DisplayToggleApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var controller: DisplayController
    @StateObject private var aliases = AliasModel()
    @StateObject private var launchAtLogin = LaunchAtLoginModel()

    init() {
        let controller = DisplayController(hardware: CGDisplayHardware(), store: FileDisabledStore.standard())
        AppDelegate.controller = controller
        _controller = StateObject(wrappedValue: controller)
    }

    var body: some Scene {
        MenuBarExtra {
            DisplayMenu(controller: controller, aliases: aliases, launchAtLogin: launchAtLogin)
        } label: {
            Image(nsImage: SharkFinIcon.image)
        }
    }
}

struct DisplayMenu: View {
    @ObservedObject var controller: DisplayController
    @ObservedObject var aliases: AliasModel
    @ObservedObject var launchAtLogin: LaunchAtLoginModel

    var body: some View {
        if !CGDisplayHardware.isAvailable {
            Text("CGSConfigureDisplayEnabled not found on this macOS")
        }
        ForEach(controller.displays, id: \.id) { display in
            Toggle(aliases.title(for: display), isOn: Binding(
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
        Menu("Rename…") {
            ForEach(controller.displays.filter { !$0.stableKey.isEmpty }, id: \.id) { display in
                Button(aliases.title(for: display)) { aliases.promptRename(display) }
            }
        }
        Button("Re-enable all") { controller.reEnableAll() }
        Divider()
        Toggle("Launch at login", isOn: Binding(
            get: { launchAtLogin.state.isOn },
            set: { _ in launchAtLogin.toggle() }
        ))
        .disabled(!launchAtLogin.state.isToggleEnabled)
        if let note = launchAtLogin.state.note {
            Text(note)
        }
        if launchAtLogin.state.showsApprovalButton {
            Button("Open Login Items Settings…") { launchAtLogin.openLoginItemsSettings() }
        }
        if let error = launchAtLogin.error {
            Text(error)
        }
        Divider()
        Button("Quit") {
            controller.shutdown()
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
