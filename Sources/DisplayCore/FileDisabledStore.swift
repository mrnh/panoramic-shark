import Foundation

/// Stores the displays the app turned off as JSON, so a relaunch after a crash
/// can still turn them back on (they are invisible to macOS while off).
public final class FileDisabledStore: DisabledStore {
    private let url: URL

    public init(url: URL) { self.url = url }

    /// ~/Library/Application Support/DisplayToggle/disabled-displays.json
    public static func standard() -> FileDisabledStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return FileDisabledStore(url: base.appendingPathComponent("DisplayToggle/disabled-displays.json"))
    }

    public func load() -> [Display] {
        guard let data = try? Data(contentsOf: url),
              let displays = try? JSONDecoder().decode([Display].self, from: data) else { return [] }
        return displays
    }

    public func save(_ displays: [Display]) {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(displays).write(to: url, options: .atomic)
        } catch {
            // Losing this file only weakens crash recovery; keep running.
        }
    }
}
