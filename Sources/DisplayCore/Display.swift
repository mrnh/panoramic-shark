/// One physical display as the app sees it.
public struct Display: Equatable, Sendable, Codable {
    public let id: UInt32
    public var name: String
    public let isBuiltin: Bool
    public var isEnabled: Bool
    /// Identifies the monitor across plug/unplug and reboots ("vendor-model-serial").
    /// `id` is only valid for the current session. Empty if unknown.
    public var stableKey: String

    public init(id: UInt32, name: String, isBuiltin: Bool, isEnabled: Bool, stableKey: String = "") {
        self.id = id
        self.name = name
        self.isBuiltin = isBuiltin
        self.isEnabled = isEnabled
        self.stableKey = stableKey
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UInt32.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        isBuiltin = try c.decode(Bool.self, forKey: .isBuiltin)
        isEnabled = try c.decode(Bool.self, forKey: .isEnabled)
        stableKey = try c.decodeIfPresent(String.self, forKey: .stableKey) ?? ""
    }
}
