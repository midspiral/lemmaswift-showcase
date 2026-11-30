// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "RopeEditor",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "RopeCore", targets: ["RopeCore"]),
    .executable(name: "RopeEditorApp", targets: ["RopeEditorApp"]),
  ],
  targets: [
    .target(name: "RopeCore"),
    .executableTarget(name: "RopeEditorApp", dependencies: ["RopeCore"]),
    .executableTarget(name: "RopeCoreTests", dependencies: ["RopeCore"]),
  ]
)
