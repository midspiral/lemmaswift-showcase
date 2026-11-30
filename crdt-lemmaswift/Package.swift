// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "CRDTSync",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "CRDTCore", targets: ["CRDTCore"]),
    .executable(name: "CRDTSyncApp", targets: ["CRDTSyncApp"]),
  ],
  targets: [
    .target(name: "CRDTCore"),
    .executableTarget(name: "CRDTSyncApp", dependencies: ["CRDTCore"]),
    .executableTarget(name: "CRDTCoreTests", dependencies: ["CRDTCore"]),
  ]
)
