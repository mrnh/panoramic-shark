import Foundation
import Testing
@testable import DisplayCore

@Suite struct AliasTests {
    let lenovo = Display(id: 3, name: "LEN L27q-30", isBuiltin: false, isEnabled: true, stableKey: "12462-26108-16843009")
    let panel = Display(id: 1, name: "Color LCD", isBuiltin: true, isEnabled: true, stableKey: "1552-41039-4251086178")

    @Test func aliasReplacesNameInTitle() {
        var book = AliasBook()
        book.setAlias("Desk monitor", for: lenovo)
        #expect(book.title(for: lenovo) == "Desk monitor")
    }

    @Test func builtinKeepsMarkerWithAlias() {
        var book = AliasBook()
        book.setAlias("Laptop", for: panel)
        #expect(book.title(for: panel) == "Laptop (built-in)")
    }

    @Test func noAliasUsesSystemName() {
        #expect(AliasBook().title(for: lenovo) == "LEN L27q-30")
        #expect(AliasBook().title(for: panel) == "Color LCD (built-in)")
    }

    @Test func aliasIsTrimmed() {
        var book = AliasBook()
        book.setAlias("  Desk  ", for: lenovo)
        #expect(book.alias(for: lenovo) == "Desk")
    }

    @Test func emptyAliasRemovesIt() {
        var book = AliasBook()
        book.setAlias("Desk", for: lenovo)
        book.setAlias("   ", for: lenovo)
        #expect(book.alias(for: lenovo) == nil)
        #expect(book.title(for: lenovo) == "LEN L27q-30")
    }

    @Test func aliasFollowsMonitorNotSessionID() {
        var book = AliasBook()
        book.setAlias("Desk", for: lenovo)
        let replugged = Display(id: 9, name: "LEN L27q-30", isBuiltin: false, isEnabled: true, stableKey: lenovo.stableKey)
        #expect(book.title(for: replugged) == "Desk")
    }

    @Test func displayWithoutStableKeyCannotGetAlias() {
        var book = AliasBook()
        let unknown = Display(id: 4, name: "Display 4", isBuiltin: false, isEnabled: false)
        book.setAlias("X", for: unknown)
        #expect(book.alias(for: unknown) == nil)
    }

    @Test func aliasesSurviveAFileRoundTrip() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent("aliases.json")
        var book = AliasBook()
        book.setAlias("Desk", for: lenovo)
        book.save(to: url)
        #expect(AliasBook.load(from: url).alias(for: lenovo) == "Desk")
        #expect(AliasBook.load(from: url.appendingPathExtension("missing")).alias(for: lenovo) == nil)
    }

    @Test func oldStoreWithoutStableKeyStillDecodes() throws {
        let json = #"[{"id":3,"isBuiltin":false,"isEnabled":false,"name":"LEN L27q-30"}]"#
        let decoded = try JSONDecoder().decode([Display].self, from: Data(json.utf8))
        #expect(decoded.first?.stableKey == "")
    }
}
