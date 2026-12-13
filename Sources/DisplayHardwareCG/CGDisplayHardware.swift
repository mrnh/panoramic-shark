import AppKit
import CoreGraphics
import DisplayCore

/// Private CoreGraphics call: CGError CGSConfigureDisplayEnabled(CGDisplayConfigRef, CGDirectDisplayID, bool)
private typealias ConfigureEnabledFn = @convention(c) (CGDisplayConfigRef?, CGDirectDisplayID, Bool) -> CGError

private let configureDisplayEnabled: ConfigureEnabledFn? = {
    guard let handle = dlopen(nil, RTLD_NOW),
          let symbol = dlsym(handle, "CGSConfigureDisplayEnabled") else { return nil }
    return unsafeBitCast(symbol, to: ConfigureEnabledFn.self)
}()

/// The only code that talks to the real displays. Kept as thin as possible.
@MainActor
public final class CGDisplayHardware: DisplayHardware {
    public static var isAvailable: Bool { configureDisplayEnabled != nil }

    /// Names seen while a display was active (NSScreen forgets disabled ones).
    private var names: [UInt32: String] = [:]

    public func onlineDisplays() -> [Display] {
        rememberScreenNames()
        let active = Set(Self.ids(CGGetActiveDisplayList))
        return Self.ids(CGGetOnlineDisplayList).filter { id in
            // A display being unplugged can linger for a moment with every
            // property reading 0xFFFFFFFF (and CGDisplayIsBuiltin = -1).
            CGDisplayVendorNumber(id) != .max &&
            !DisplayPolicy.isPlaceholder(vendor: CGDisplayVendorNumber(id), model: CGDisplayModelNumber(id))
        }.map { id in
            let builtin = CGDisplayIsBuiltin(id) != 0
            return Display(
                id: id,
                name: names[id] ?? (builtin ? "Built-in Display" : "Display \(id)"),
                isBuiltin: builtin,
                isEnabled: active.contains(id),
                stableKey: "\(CGDisplayVendorNumber(id))-\(CGDisplayModelNumber(id))-\(CGDisplaySerialNumber(id))"
            )
        }
    }

    public func setEnabled(_ id: UInt32, _ enabled: Bool) -> Bool {
        guard let configureDisplayEnabled else { return false }
        var config: CGDisplayConfigRef?
        guard CGBeginDisplayConfiguration(&config) == .success else { return false }
        guard configureDisplayEnabled(config, id, enabled) == .success else {
            CGCancelDisplayConfiguration(config)
            return false
        }
        // .forSession: logging out always brings every display back.
        return CGCompleteDisplayConfiguration(config, .forSession) == .success
    }

    public init() {}

    private func rememberScreenNames() {
        for screen in NSScreen.screens {
            if let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber {
                names[number.uint32Value] = screen.localizedName
            }
        }
    }

    private static func ids(
        _ list: (UInt32, UnsafeMutablePointer<CGDirectDisplayID>?, UnsafeMutablePointer<UInt32>?) -> CGError
    ) -> [UInt32] {
        var buffer = [CGDirectDisplayID](repeating: 0, count: 32)
        var count: UInt32 = 0
        guard list(UInt32(buffer.count), &buffer, &count) == .success else { return [] }
        return Array(buffer.prefix(Int(count)))
    }
}
