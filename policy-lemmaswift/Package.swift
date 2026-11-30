// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "PolicyEngine",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "PolicyCore", targets: ["PolicyCore"]),
    .executable(name: "PolicyLabApp", targets: ["PolicyLabApp"]),
  ],
  targets: [
    .target(name: "PolicyCore"),
    .executableTarget(name: "PolicyLabApp", dependencies: ["PolicyCore"]),
    .executableTarget(name: "PolicyCoreTests", dependencies: ["PolicyCore"]),
  ]
)
