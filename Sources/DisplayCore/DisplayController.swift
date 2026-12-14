import Combine

/// Applies the safety policy to real (or fake) hardware and publishes the menu state.
@MainActor
public final class DisplayController: ObservableObject {
    @Published public private(set) var displays: [Display] = []
    @Published public private(set) var lastError: String?
    /// Called after this controller actually turned a display on or off.
    public var onLayoutChange: (() -> Void)?

    private let hardware: DisplayHardware
    private let store: DisabledStore
    /// Displays this app turned off, keyed by id. They vanish from the online
    /// list while off, so this is the only way to find them again.
    private var disabledByUs: [UInt32: Display]

    public init(hardware: DisplayHardware, store: DisabledStore) {
        self.hardware = hardware
        self.store = store
        self.disabledByUs = Dictionary(store.load().map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    }

    /// Safety rule 3: every launch starts with all displays on.
    public func launch() { reEnableAll() }

    /// Safety rule 3: quit and signals turn everything back on.
    public func shutdown() { reEnableAll() }

    public func canToggle(_ id: UInt32) -> Bool {
        guard let d = displays.first(where: { $0.id == id }) else { return false }
        return d.isEnabled ? DisplayPolicy.canDisable(id, in: displays) : true
    }

    public func toggle(_ id: UInt32) {
        refresh()
        guard let d = displays.first(where: { $0.id == id }) else { return }
        if d.isEnabled {
            guard DisplayPolicy.canDisable(id, in: displays) else {
                lastError = "\(d.name) is the last active display and stays on."
                return
            }
            if hardware.setEnabled(id, false) {
                var off = d
                off.isEnabled = false
                disabledByUs[id] = off
                persist()
                lastError = nil
                onLayoutChange?()
            } else {
                lastError = "Could not turn off \(d.name)."
            }
        } else {
            lastError = enable([id]) ? nil : "Could not turn on \(d.name)."
        }
        refresh()
    }

    public func reEnableAll() {
        refresh()
        let ids = DisplayPolicy.displaysToReEnableAll(displays)
        lastError = enable(ids) ? nil : "Could not turn every display back on."
        refresh()
    }

    /// Safety rule 2: called after displays were plugged in or out.
    public func handleReconfiguration() {
        // macOS has settled on a new configuration: a remembered display that is
        // active again was turned on by someone else. (Not done in every refresh:
        // right after our own "off" call the list can still show it as active.)
        for d in hardware.onlineDisplays() where d.isEnabled { disabledByUs[d.id] = nil }
        refresh()
        let ids = DisplayPolicy.displaysToReEnable(afterReconfiguration: displays)
        guard !ids.isEmpty else { return }
        if !enable(ids) { lastError = "Could not turn the built-in display back on." }
        refresh()
    }

    /// Turns displays on. A remembered display is forgotten once the call
    /// succeeds, even if it does not come back (it was unplugged while off).
    private func enable(_ ids: [UInt32]) -> Bool {
        var allOK = true
        var changed = false
        for id in ids {
            if hardware.setEnabled(id, true) {
                disabledByUs[id] = nil
                changed = true
            } else {
                allOK = false
            }
        }
        persist()
        if changed { onLayoutChange?() }
        return allOK
    }

    private func refresh() {
        let online = hardware.onlineDisplays()
        let onlineIDs = Set(online.map(\.id))
        let remembered = disabledByUs.values.filter { !onlineIDs.contains($0.id) }
        displays = (online + remembered).sorted {
            $0.isBuiltin != $1.isBuiltin ? $0.isBuiltin : $0.id < $1.id
        }
        persist()
    }

    private func persist() {
        store.save(disabledByUs.values.sorted { $0.id < $1.id })
    }
}
