import Testing
@testable import DisplayCore

let builtinOn = Display(id: 1, name: "Color LCD", isBuiltin: true, isEnabled: true)
let builtinOff = Display(id: 1, name: "Color LCD", isBuiltin: true, isEnabled: false)
let extOn = Display(id: 3, name: "LEN L27q-30", isBuiltin: false, isEnabled: true)
let extOff = Display(id: 3, name: "LEN L27q-30", isBuiltin: false, isEnabled: false)
let ext2On = Display(id: 4, name: "Dell", isBuiltin: false, isEnabled: true)

@Suite struct DisplayPolicyTests {
    @Test func lastActiveCannotBeDisabled() {
        #expect(!DisplayPolicy.canDisable(3, in: [builtinOff, extOn]))
        #expect(!DisplayPolicy.canDisable(1, in: [builtinOn]))
    }

    @Test func nonLastActiveCanBeDisabled() {
        #expect(DisplayPolicy.canDisable(1, in: [builtinOn, extOn]))
        #expect(DisplayPolicy.canDisable(3, in: [builtinOn, extOn]))
    }

    @Test func unknownDisplayCannotBeDisabled() {
        #expect(!DisplayPolicy.canDisable(99, in: [builtinOn, extOn]))
    }

    @Test func externalUnpluggedReEnablesBuiltin() {
        #expect(DisplayPolicy.displaysToReEnable(afterReconfiguration: [builtinOff]) == [1])
    }

    @Test func oneOfTwoExternalsUnpluggedChangesNothing() {
        #expect(DisplayPolicy.displaysToReEnable(afterReconfiguration: [builtinOff, extOn]).isEmpty)
    }

    @Test func noEnabledDisplayReEnablesBuiltin() {
        #expect(DisplayPolicy.displaysToReEnable(afterReconfiguration: [builtinOff, extOff]) == [1])
    }

    @Test func noEnabledDisplayWithoutBuiltinReEnablesFirst() {
        let a = Display(id: 5, name: "A", isBuiltin: false, isEnabled: false)
        let b = Display(id: 6, name: "B", isBuiltin: false, isEnabled: false)
        #expect(DisplayPolicy.displaysToReEnable(afterReconfiguration: [a, b]) == [5])
    }

    @Test func healthyConfigurationChangesNothing() {
        #expect(DisplayPolicy.displaysToReEnable(afterReconfiguration: [builtinOn, extOn, ext2On]).isEmpty)
        #expect(DisplayPolicy.displaysToReEnable(afterReconfiguration: []).isEmpty)
    }

    @Test func reEnableAllListsDisabled() {
        #expect(DisplayPolicy.displaysToReEnableAll([builtinOff, extOn, extOff]) == [1, 3])
        #expect(DisplayPolicy.displaysToReEnableAll([builtinOn, extOn]).isEmpty)
    }

    @Test func builtinTitleHasSuffix() {
        #expect(DisplayPolicy.menuTitle(for: builtinOn) == "Color LCD (built-in)")
        #expect(DisplayPolicy.menuTitle(for: extOn) == "LEN L27q-30")
    }

    // Seen on macOS 26.7.3 when the last active display was unplugged:
    // vendor 1970170734 ('unkn'), model 1986622068 ('virt'), 0x0 mm.
    @Test func macOSStandInDisplayIsPlaceholder() {
        #expect(DisplayPolicy.isPlaceholder(vendor: 1970170734, model: 1986622068))
    }

    @Test func realDisplaysAreNotPlaceholders() {
        #expect(!DisplayPolicy.isPlaceholder(vendor: 12462, model: 26108)) // LEN L27q-30
        #expect(!DisplayPolicy.isPlaceholder(vendor: 1552, model: 41039))  // built-in
    }
}
