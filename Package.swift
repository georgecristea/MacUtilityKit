// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "MacUtilityKit",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "MacUtilityKit", targets: ["MacUtilityKit"]),
        // Separate product so apps that don't update themselves don't link Sparkle.
        .library(name: "MUKUpdater", targets: ["MUKUpdater"])
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.10.1")
    ],
    targets: [
        .target(name: "MacUtilityKit"),
        .target(name: "MUKUpdater", dependencies: ["MacUtilityKit", .product(name: "Sparkle", package: "Sparkle")]),
        .testTarget(name: "MacUtilityKitTests", dependencies: ["MacUtilityKit"])
    ],
    swiftLanguageVersions: [.v5]
)
