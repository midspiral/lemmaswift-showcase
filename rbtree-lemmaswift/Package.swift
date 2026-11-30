// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "RBTreeLemmaSwift",
  platforms: [.macOS(.v14)],
  products: [
    .library(name: "RBTreeCore", targets: ["RBTreeCore"]),
    .executable(name: "RBTreeCoreTests", targets: ["RBTreeCoreTests"]),
    .executable(name: "RBTreeLabApp", targets: ["RBTreeLabApp"]),
  ],
  targets: [
    .target(name: "RBTreeCore", path: "Sources/RBTreeCore"),
    .executableTarget(
      name: "RBTreeCoreTests",
      dependencies: ["RBTreeCore"],
      path: "Tests/RBTreeCoreTests"
    ),
    .executableTarget(
      name: "RBTreeLabApp",
      dependencies: ["RBTreeCore"],
      path: "Apps/RBTreeLabApp"
    ),
  ]
)
