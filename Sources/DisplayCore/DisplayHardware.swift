/// Thin boundary to the real display hardware.
@MainActor
public protocol DisplayHardware: AnyObject {
    /// Displays macOS currently reports. `isEnabled` means "active".
    /// On macOS 26 a disabled display is missing from this list entirely.
    func onlineDisplays() -> [Display]
    /// Returns true on success.
    func setEnabled(_ id: UInt32, _ enabled: Bool) -> Bool
}

/// Remembers which displays the app turned off, across launches and crashes.
public protocol DisabledStore: AnyObject {
    func load() -> [Display]
    func save(_ displays: [Display])
}
