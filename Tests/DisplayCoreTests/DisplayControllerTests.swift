import Testing
@testable import DisplayCore

@MainActor @Suite struct DisplayControllerTests {
    func make(_ displays: [Display], store: MemoryStore = MemoryStore()) -> (DisplayController, FakeHardware, MemoryStore) {
        let hw = FakeHardware(displays)
        return (DisplayController(hardware: hw, store: store), hw, store)
    }

    @Test func launchListsDisplaysBuiltinFirst() {
        let (c, _, _) = make([extOn, builtinOn])
        c.launch()
        #expect(c.displays.map(\.id) == [1, 3])
    }

    @Test func toggleDisablesAndKeepsDisplayListed() {
        let (c, hw, _) = make([builtinOn, extOn])
        c.launch()
        c.toggle(3)
        #expect(hw.isEnabled(3) == false)
        #expect(c.displays == [builtinOn, extOff])
    }

    @Test func toggleRefusesLastActive() {
        let (c, hw, _) = make([builtinOn, extOn])
        c.launch()
        c.toggle(3)
        c.toggle(1)
        #expect(hw.isEnabled(1) == true)
        #expect(c.lastError != nil)
    }

    @Test func toggleOnReEnablesDisabledDisplay() {
        let (c, hw, store) = make([builtinOn, extOn])
        c.launch()
        c.toggle(3)
        c.toggle(3)
        #expect(hw.isEnabled(3) == true)
        #expect(c.displays == [builtinOn, extOn])
        #expect(store.saved.isEmpty)
    }

    @Test func disabledDisplayIsPersisted() {
        let (c, _, store) = make([builtinOn, extOn])
        c.launch()
        c.toggle(1)
        #expect(store.saved == [builtinOff])
    }

    @Test func rememberedDisabledDisplayIsReEnabled() {
        let (c, hw, _) = make([builtinOn, extOn])
        c.launch()
        c.toggle(3)
        c.reEnableAll()
        #expect(hw.isEnabled(3) == true)
        #expect(c.displays == [builtinOn, extOn])
    }

    @Test func launchReEnablesPersistedDisplays() {
        // Previous run crashed while the external was off.
        let (c, hw, store) = make([builtinOn, extOff], store: MemoryStore([extOff]))
        c.launch()
        #expect(hw.isEnabled(3) == true)
        #expect(store.saved.isEmpty)
        #expect(c.displays == [builtinOn, extOn])
    }

    @Test func externalUnpluggedReEnablesBuiltin() {
        let (c, hw, _) = make([builtinOn, extOn])
        c.launch()
        c.toggle(1)
        hw.unplug(3)
        c.handleReconfiguration()
        #expect(hw.isEnabled(1) == true)
        #expect(c.displays == [builtinOn])
    }

    @Test func oneOfTwoExternalsUnpluggedChangesNothing() {
        let (c, hw, _) = make([builtinOn, extOn, ext2On])
        c.launch()
        c.toggle(1)
        hw.unplug(4)
        c.handleReconfiguration()
        #expect(hw.isEnabled(1) == false)
        #expect(c.displays == [builtinOff, extOn])
    }

    @Test func failedToggleKeepsStateAndReportsError() {
        let (c, hw, store) = make([builtinOn, extOn])
        c.launch()
        hw.failingIDs = [3]
        c.toggle(3)
        #expect(hw.isEnabled(3) == true)
        #expect(c.displays == [builtinOn, extOn])
        #expect(c.lastError != nil)
        #expect(store.saved.isEmpty)
    }

    @Test func successfulActionClearsError() {
        let (c, hw, _) = make([builtinOn, extOn])
        c.launch()
        hw.failingIDs = [3]
        c.toggle(3)
        hw.failingIDs = []
        c.toggle(3)
        #expect(c.lastError == nil)
    }

    @Test func reEnabledDisplayThatIsGoneIsForgotten() {
        // External was turned off, then unplugged while off.
        let (c, hw, store) = make([builtinOn, extOn])
        c.launch()
        c.toggle(3)
        hw.unplug(3)
        c.reEnableAll()
        #expect(c.displays == [builtinOn])
        #expect(store.saved.isEmpty)
    }

    @Test func failedReEnableKeepsRememberedDisplay() {
        let (c, hw, store) = make([builtinOn, extOn])
        c.launch()
        c.toggle(3)
        hw.failingIDs = [3]
        c.reEnableAll()
        #expect(c.displays == [builtinOn, extOff])
        #expect(store.saved == [extOff])
        #expect(c.lastError != nil)
    }

    @Test func shutdownReEnablesAll() {
        let (c, hw, store) = make([builtinOn, extOn])
        c.launch()
        c.toggle(1)
        c.shutdown()
        #expect(hw.isEnabled(1) == true)
        #expect(store.saved.isEmpty)
    }

    @Test func canToggleReflectsSafetyRule() {
        let (c, _, _) = make([builtinOn, extOn])
        c.launch()
        c.toggle(3)
        #expect(!c.canToggle(1))
        #expect(c.canToggle(3))
    }

    @Test func displayStillListedRightAfterDisableIsNotForgotten() {
        let (c, hw, store) = make([builtinOn, extOn])
        c.launch()
        hw.staleAfterNextSet = [builtinOn, extOn]
        c.toggle(3)
        #expect(store.saved == [extOff])
        c.handleReconfiguration()
        #expect(c.displays == [builtinOn, extOff])
    }

    @Test func displayTurnedOnElsewhereIsForgottenOnReconfiguration() {
        let (c, hw, store) = make([builtinOn, extOn])
        c.launch()
        c.toggle(3)
        hw.connected[1].isEnabled = true
        c.handleReconfiguration()
        #expect(c.displays == [builtinOn, extOn])
        #expect(store.saved.isEmpty)
    }

    // Spotlight (Siri AI) keeps the old screen layout after our switches,
    // so the app restarts it whenever the controller changed the layout.
    func counting(_ c: DisplayController) -> () -> Int {
        var n = 0
        c.onLayoutChange = { n += 1 }
        return { n }
    }

    @Test func toggleOffReportsLayoutChange() {
        let (c, _, _) = make([builtinOn, extOn])
        c.launch()
        let changes = counting(c)
        c.toggle(1)
        #expect(changes() == 1)
    }

    @Test func toggleOnReportsLayoutChange() {
        let (c, _, _) = make([builtinOn, extOn])
        c.launch()
        c.toggle(1)
        let changes = counting(c)
        c.toggle(1)
        #expect(changes() == 1)
    }

    @Test func refusedToggleReportsNothing() {
        let (c, _, _) = make([builtinOn, extOn])
        c.launch()
        c.toggle(3)
        let changes = counting(c)
        c.toggle(1)
        #expect(changes() == 0)
    }

    @Test func failedToggleReportsNothing() {
        let (c, hw, _) = make([builtinOn, extOn])
        c.launch()
        hw.failingIDs = [3]
        let changes = counting(c)
        c.toggle(3)
        #expect(changes() == 0)
    }

    @Test func reEnableAllReportsOnlyWhenSomethingWasOff() {
        let (c, _, _) = make([builtinOn, extOn])
        c.launch()
        let changes = counting(c)
        c.reEnableAll()
        #expect(changes() == 0)
        c.toggle(3)
        c.reEnableAll()
        #expect(changes() == 2)
    }

    @Test func autoReEnableOnUnplugReportsLayoutChange() {
        let (c, hw, _) = make([builtinOn, extOn])
        c.launch()
        c.toggle(1)
        let changes = counting(c)
        hw.unplug(3)
        c.handleReconfiguration()
        #expect(changes() == 1)
    }

    @Test func plainReconfigurationReportsNothing() {
        let (c, _, _) = make([builtinOn, extOn])
        c.launch()
        let changes = counting(c)
        c.handleReconfiguration()
        #expect(changes() == 0)
    }
}
