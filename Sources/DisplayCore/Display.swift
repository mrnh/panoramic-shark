/// One physical display as the app sees it.
public struct Display: Equatable, Sendable, Codable {
    public let id: UInt32
    public var name: String
    public let isBuiltin: Bool
    public var isEnabled: Bool

    public init(id: UInt32, name: String, isBuiltin: Bool, isEnabled: Bool) {
        self.id = id
        self.name = name
        self.isBuiltin = isBuiltin
        self.isEnabled = isEnabled
    }
}
