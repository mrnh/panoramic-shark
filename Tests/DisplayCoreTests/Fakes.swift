@testable import DisplayCore

/// Behaves like macOS 26.7.3: a disabled display disappears from the online list.
final class FakeHardware: DisplayHardware {
    var connected: [Display]
    var failingIDs: Set<UInt32> = []
    var calls: [(UInt32, Bool)] = []

    init(_ connected: [Display]) { self.connected = connected }

    /// When set, the next `onlineDisplays()` returns this instead (macOS
    /// updating its list a moment after a change).
    var staleOnce: [Display]?
    /// Becomes `staleOnce` when the next `setEnabled` call happens.
    var staleAfterNextSet: [Display]?

    func onlineDisplays() -> [Display] {
        if let stale = staleOnce { staleOnce = nil; return stale }
        return connected.filter(\.isEnabled)
    }

    func setEnabled(_ id: UInt32, _ enabled: Bool) -> Bool {
        calls.append((id, enabled))
        if let stale = staleAfterNextSet { staleOnce = stale; staleAfterNextSet = nil }
        if failingIDs.contains(id) { return false }
        if let i = connected.firstIndex(where: { $0.id == id }) { connected[i].isEnabled = enabled }
        return true
    }

    func isEnabled(_ id: UInt32) -> Bool? { connected.first { $0.id == id }?.isEnabled }
    func unplug(_ id: UInt32) { connected.removeAll { $0.id == id } }
}

final class MemoryStore: DisabledStore {
    var saved: [Display]
    init(_ saved: [Display] = []) { self.saved = saved }
    func load() -> [Display] { saved }
    func save(_ displays: [Display]) { saved = displays }
}
