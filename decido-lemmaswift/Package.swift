// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "DecisionCorePackage",
  platforms: [
    .iOS(.v17),
    .macOS(.v14),
  ],
  products: [
    .library(name: "DecisionCore", targets: ["DecisionCore"]),
  ],
  targets: [
    .target(
      name: "DecisionCore",
      path: "Sources/DecisionCore"
    ),
    .testTarget(
      name: "DecisionCoreTests",
      dependencies: ["DecisionCore"],
      path: "Tests/DecisionCoreTests"
    ),
  ]
)
