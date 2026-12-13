import Foundation

/// User-chosen display names, shown in the menu only. Keyed by `Display.stableKey`
/// so an alias sticks to the monitor, not to the session's display id.
public struct AliasBook: Equatable, Sendable, Codable {
    private var aliases: [String: String] = [:]

    public init() {}

    public func alias(for display: Display) -> String? {
        display.stableKey.isEmpty ? nil : aliases[display.stableKey]
    }

    /// Whitespace is trimmed; an empty alias removes it.
    public mutating func setAlias(_ alias: String, for display: Display) {
        guard !display.stableKey.isEmpty else { return }
        let trimmed = alias.trimmingCharacters(in: .whitespacesAndNewlines)
        aliases[display.stableKey] = trimmed.isEmpty ? nil : trimmed
    }

    /// Alias (or system name), with " (built-in)" for the internal display.
    public func title(for display: Display) -> String {
        var named = display
        named.name = alias(for: display) ?? display.name
        return DisplayPolicy.menuTitle(for: named)
    }

    /// ~/Library/Application Support/DisplayToggle/aliases.json
    public static var standardURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DisplayToggle/aliases.json")
    }

    public static func load(from url: URL) -> AliasBook {
        guard let data = try? Data(contentsOf: url),
              let book = try? JSONDecoder().decode(AliasBook.self, from: data) else { return AliasBook() }
        return book
    }

    public func save(to url: URL) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(self).write(to: url, options: .atomic)
    }
}
