// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "WireLemmaSwift",
  platforms: [.macOS(.v14)],
  products: [
    .library(name: "WireCore", targets: ["WireCore"]),
    .executable(name: "WireCoreTests", targets: ["WireCoreTests"]),
    .executable(name: "WireInspectorApp", targets: ["WireInspectorApp"]),
  ],
  targets: [
    .target(name: "WireCore", path: "Sources/WireCore"),
    .executableTarget(
      name: "WireCoreTests",
      dependencies: ["WireCore"],
      path: "Tests/WireCoreTests"
    ),
    .executableTarget(
      name: "WireInspectorApp",
      dependencies: ["WireCore"],
      path: "Apps/WireInspectorApp"
    ),
  ]
)
