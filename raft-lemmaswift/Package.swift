// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "RaftConsensus",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "RaftCore", targets: ["RaftCore"]),
    .executable(name: "RaftLabApp", targets: ["RaftLabApp"]),
  ],
  targets: [
    .target(name: "RaftCore"),
    .executableTarget(name: "RaftLabApp", dependencies: ["RaftCore"]),
    .executableTarget(name: "RaftCoreTests", dependencies: ["RaftCore"]),
  ]
)
