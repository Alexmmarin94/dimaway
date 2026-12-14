// swift-tools-version: 5.9
import PackageDescription

var targets: [Target] = [
    .target(name: "DimAwayCore"),
    .testTarget(name: "DimAwayCoreTests", dependencies: ["DimAwayCore"])
]

#if os(macOS)
targets += [
    .target(name: "DisplayBridge", linkerSettings: [
        .linkedFramework("IOKit"), .linkedFramework("CoreGraphics")
    ]),
    .executableTarget(name: "DimAway", dependencies: ["DimAwayCore", "DisplayBridge"]),
    .testTarget(name: "MacTests", dependencies: ["DimAway", "DimAwayCore"])
]
#endif

let package = Package(name: "DimAway", platforms: [.macOS(.v14)], targets: targets)
