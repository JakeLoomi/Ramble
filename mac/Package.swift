// swift-tools-version: 6.0
import PackageDescription

// RambleCore decides things and can be tested anywhere. Ramble is the Mac app around it. No dependencies.
let package = Package(
    name: "Ramble",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "RambleCore"),
        .executableTarget(name: "Ramble", dependencies: ["RambleCore"]),
        .testTarget(name: "RambleCoreTests", dependencies: ["RambleCore"]),
    ]
)
