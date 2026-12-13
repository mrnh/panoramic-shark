import AppKit
import DisplayCore

/// Holds the alias book for the menu and saves every change.
@MainActor
final class AliasModel: ObservableObject {
    @Published private(set) var book: AliasBook
    private let url: URL

    init(url: URL = AliasBook.standardURL) {
        self.url = url
        self.book = AliasBook.load(from: url)
    }

    func title(for display: Display) -> String { book.title(for: display) }

    /// Asks for a new alias in a small dialog. Empty resets to the system name.
    func promptRename(_ display: Display) {
        let alert = NSAlert()
        alert.messageText = "Rename \"\(display.name)\""
        alert.informativeText = "Shown in this menu only. Leave empty to use the system name."
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 240, height: 24))
        field.stringValue = book.alias(for: display) ?? ""
        field.placeholderString = display.name
        alert.accessoryView = field
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = field
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        book.setAlias(field.stringValue, for: display)
        book.save(to: url)
    }
}
