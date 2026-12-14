/// Mirrors SMAppService.Status without importing ServiceManagement.
public enum LoginItemStatus: Sendable {
    case enabled, notRegistered, requiresApproval, notFound
}

public enum LoginItemAction: Sendable {
    case register, unregister
}

/// What the "Launch at login" menu row shows.
public struct LoginItemMenuState: Equatable, Sendable {
    public var isOn: Bool
    public var isToggleEnabled: Bool
    public var note: String?
    public var showsApprovalButton: Bool

    public init(isOn: Bool, isToggleEnabled: Bool, note: String?, showsApprovalButton: Bool) {
        self.isOn = isOn
        self.isToggleEnabled = isToggleEnabled
        self.note = note
        self.showsApprovalButton = showsApprovalButton
    }
}

public enum LoginItemPolicy {
    /// Login items need an app bundle; under `swift run` the row is greyed out.
    public static func menuState(status: LoginItemStatus, runningFromAppBundle: Bool) -> LoginItemMenuState {
        guard runningFromAppBundle else {
            return LoginItemMenuState(isOn: false, isToggleEnabled: false,
                                      note: "Only works when started as DisplayToggle.app", showsApprovalButton: false)
        }
        switch status {
        case .enabled:
            return LoginItemMenuState(isOn: true, isToggleEnabled: true, note: nil, showsApprovalButton: false)
        case .requiresApproval:
            return LoginItemMenuState(isOn: true, isToggleEnabled: true,
                                      note: "Needs your OK in System Settings → Login Items", showsApprovalButton: true)
        case .notRegistered, .notFound:
            return LoginItemMenuState(isOn: false, isToggleEnabled: true, note: nil, showsApprovalButton: false)
        }
    }

    public static func actionOnToggle(from status: LoginItemStatus) -> LoginItemAction {
        switch status {
        case .enabled, .requiresApproval: .unregister
        case .notRegistered, .notFound: .register
        }
    }
}
