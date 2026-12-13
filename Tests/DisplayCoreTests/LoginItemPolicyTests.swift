import Testing
@testable import DisplayCore

@Suite struct LoginItemPolicyTests {
    @Test func outsideAppBundleToggleIsOffAndDisabledWithHint() {
        let s = LoginItemPolicy.menuState(status: .notRegistered, runningFromAppBundle: false)
        #expect(!s.isOn)
        #expect(!s.isToggleEnabled)
        #expect(s.note == "Only works when started as DisplayToggle.app")
        #expect(!s.showsApprovalButton)
    }

    @Test func enabledShowsOn() {
        let s = LoginItemPolicy.menuState(status: .enabled, runningFromAppBundle: true)
        #expect(s == LoginItemMenuState(isOn: true, isToggleEnabled: true, note: nil, showsApprovalButton: false))
    }

    @Test func notRegisteredShowsOff() {
        let s = LoginItemPolicy.menuState(status: .notRegistered, runningFromAppBundle: true)
        #expect(s == LoginItemMenuState(isOn: false, isToggleEnabled: true, note: nil, showsApprovalButton: false))
    }

    @Test func notFoundShowsOff() {
        #expect(!LoginItemPolicy.menuState(status: .notFound, runningFromAppBundle: true).isOn)
    }

    @Test func requiresApprovalShowsOnWithApprovalButton() {
        let s = LoginItemPolicy.menuState(status: .requiresApproval, runningFromAppBundle: true)
        #expect(s.isOn)
        #expect(s.isToggleEnabled)
        #expect(s.note == "Needs your OK in System Settings → Login Items")
        #expect(s.showsApprovalButton)
    }

    @Test func togglingTurnsRegisteredOffAndOthersOn() {
        #expect(LoginItemPolicy.actionOnToggle(from: .enabled) == .unregister)
        #expect(LoginItemPolicy.actionOnToggle(from: .requiresApproval) == .unregister)
        #expect(LoginItemPolicy.actionOnToggle(from: .notRegistered) == .register)
        #expect(LoginItemPolicy.actionOnToggle(from: .notFound) == .register)
    }
}
