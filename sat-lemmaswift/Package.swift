// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "SATLemmaSwift",
  platforms: [.macOS(.v14)],
  products: [
    .library(name: "SATCore", targets: ["SATCore"]),
    .executable(name: "SATCoreTests", targets: ["SATCoreTests"]),
    .executable(name: "SATLabApp", targets: ["SATLabApp"]),
  ],
  targets: [
    .target(name: "SATCore", path: "Sources/SATCore"),
    .executableTarget(
      name: "SATCoreTests",
      dependencies: ["SATCore"],
      path: "Tests/SATCoreTests"
    ),
    .executableTarget(
      name: "SATLabApp",
      dependencies: ["SATCore"],
      path: "Apps/SATLabApp"
    ),
  ]
)
