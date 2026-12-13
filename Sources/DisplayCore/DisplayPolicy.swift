/// Pure safety rules over a list of displays. No hardware access.
public enum DisplayPolicy {
    /// Safety rule 1: a display may be disabled only if it is enabled and
    /// at least one other display stays enabled.
    public static func canDisable(_ id: UInt32, in displays: [Display]) -> Bool {
        guard let target = displays.first(where: { $0.id == id }), target.isEnabled else { return false }
        return displays.contains { $0.id != id && $0.isEnabled }
    }

    /// Safety rule 2 (plus a general "never zero displays" guard): which displays
    /// to turn back on after the display configuration changed.
    public static func displaysToReEnable(afterReconfiguration displays: [Display]) -> [UInt32] {
        guard !displays.isEmpty else { return [] }
        let builtin = displays.first { $0.isBuiltin }
        let noExternalLeft = !displays.contains { !$0.isBuiltin }
        let noneEnabled = !displays.contains { $0.isEnabled }

        if let builtin, !builtin.isEnabled, noExternalLeft || noneEnabled {
            return [builtin.id]
        }
        if noneEnabled, let first = displays.first {
            return [first.id]
        }
        return []
    }

    /// Ids of every disabled display, for "Re-enable all", quit and launch.
    public static func displaysToReEnableAll(_ displays: [Display]) -> [UInt32] {
        displays.filter { !$0.isEnabled }.map(\.id)
    }

    public static func menuTitle(for display: Display) -> String {
        display.isBuiltin ? "\(display.name) (built-in)" : display.name
    }

    /// macOS adds a stand-in display when the last active display goes away
    /// (seen on 26.7.3: vendor 'unkn', model 'virt'). It is not a real monitor,
    /// so it must not count as an external display for safety rule 2.
    public static func isPlaceholder(vendor: UInt32, model: UInt32) -> Bool {
        vendor == fourCC("unkn") && model == fourCC("virt")
    }

    private static func fourCC(_ s: StaticString) -> UInt32 {
        s.withUTF8Buffer { $0.reduce(0) { $0 << 8 | UInt32($1) } }
    }
}
