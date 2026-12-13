// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DisplayToggle",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "DisplayCore"),
        .target(name: "DisplayHardwareCG", dependencies: ["DisplayCore"]),
        .executableTarget(name: "DisplayToggle", dependencies: ["DisplayCore", "DisplayHardwareCG"]),
        // Scripted check on real hardware (see README). Never touches the built-in display.
        .executableTarget(name: "hwcheck", dependencies: ["DisplayCore", "DisplayHardwareCG"]),
        .testTarget(name: "DisplayCoreTests", dependencies: ["DisplayCore"]),
    ]
)
