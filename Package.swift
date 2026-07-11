// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Fanqie",
    defaultLocalization: "zh-Hans",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .executable(name: "Fanqie", targets: ["FanqieApp"]),
    ],
    targets: [
        .target(name: "FanqieCore"),
        .executableTarget(
            name: "FanqieApp",
            dependencies: ["FanqieCore"]
        ),
        .testTarget(
            name: "FanqieCoreTests",
            dependencies: ["FanqieCore"]
        ),
    ],
    swiftLanguageModes: [.v5]
)
