// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NinebotDash",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "NinebotDashCore",
            targets: ["NinebotDashCore"]
        ),
        .executable(
            name: "NinebotDashPreview",
            targets: ["NinebotDashPreview"]
        )
    ],
    targets: [
        .target(
            name: "NinebotDashCore",
            path: "Sources/NinebotDashCore",
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .executableTarget(
            name: "NinebotDashPreview",
            dependencies: ["NinebotDashCore"],
            path: "Sources/NinebotDashPreview",
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .testTarget(
            name: "NinebotDashCoreTests",
            dependencies: ["NinebotDashCore"],
            path: "Tests/NinebotDashCoreTests",
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        )
    ]
)
