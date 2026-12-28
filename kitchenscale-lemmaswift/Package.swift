// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KitchenScale",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "KitchenScaleCore",
            targets: ["KitchenScaleCore"]
        )
    ],
    targets: [
        .target(
            name: "KitchenScaleCore",
            path: "Sources/KitchenScaleCore"
        ),
        .testTarget(
            name: "KitchenScaleCoreTests",
            dependencies: ["KitchenScaleCore"],
            path: "Tests/KitchenScaleCoreTests"
        )
    ]
)
