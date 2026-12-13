// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DisplayToggle",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "DisplayCore"),
        .executableTarget(name: "DisplayToggle", dependencies: ["DisplayCore"]),
        .testTarget(name: "DisplayCoreTests", dependencies: ["DisplayCore"]),
    ]
)
