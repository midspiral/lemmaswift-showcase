// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "Sayings",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "SayingsCore", targets: ["SayingsCore"]),
    .executable(name: "SayingsApp", targets: ["SayingsApp"]),
  ],
  targets: [
    .target(name: "SayingsCore"),
    .executableTarget(name: "SayingsApp", dependencies: ["SayingsCore"]),
    .executableTarget(name: "SayingsCoreTests", dependencies: ["SayingsCore"]),
  ]
)
