import AppKit
import DisplayCore
import ServiceManagement

/// Thin wrapper around SMAppService.mainApp for the "Launch at login" row.
@MainActor
final class LaunchAtLoginModel: ObservableObject {
    @Published private(set) var state: LoginItemMenuState
    @Published private(set) var error: String?
    private var status: LoginItemStatus = .notRegistered
    private var approvalPoll: Timer?

    /// SMAppService needs a real .app bundle; `swift run` has none.
    let runningFromAppBundle = Bundle.main.bundleURL.pathExtension == "app"

    init() {
        state = LoginItemPolicy.menuState(status: .notRegistered, runningFromAppBundle: runningFromAppBundle)
        refresh()
    }

    func toggle() {
        guard runningFromAppBundle else { return }
        do {
            switch LoginItemPolicy.actionOnToggle(from: status) {
            case .register: try SMAppService.mainApp.register()
            case .unregister: try SMAppService.mainApp.unregister()
            }
            error = nil
        } catch {
            self.error = "Launch at login failed: \(error.localizedDescription)"
        }
        refresh()
    }

    func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    func refresh() {
        status = switch SMAppService.mainApp.status {
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notFound: .notFound
        default: .notRegistered
        }
        state = LoginItemPolicy.menuState(status: status, runningFromAppBundle: runningFromAppBundle)
        // Approval happens in System Settings; watch for it while it is pending.
        if status == .requiresApproval, approvalPoll == nil {
            approvalPoll = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
        } else if status != .requiresApproval {
            approvalPoll?.invalidate()
            approvalPoll = nil
        }
    }
}
