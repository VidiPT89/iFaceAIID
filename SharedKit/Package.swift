// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SharedKit",
    platforms: [
        .iOS(.v16),
        .macOS(.v13),
    ],
    products: [
        .library(name: "SharedKit", targets: ["SharedKit"]),
    ],
    targets: [
        .target(name: "SharedKit", resources: [.process("Resources")]),
        .testTarget(name: "SharedKitTests", dependencies: ["SharedKit"], resources: [.copy("Fixtures")]),
    ]
)
