// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "RegexLemmaSwift",
  platforms: [.macOS(.v14)],
  products: [
    .library(name: "RegexCore", targets: ["RegexCore"]),
    .executable(name: "RegexCoreTests", targets: ["RegexCoreTests"]),
    .executable(name: "RegexLabApp", targets: ["RegexLabApp"]),
  ],
  targets: [
    .target(name: "RegexCore", path: "Sources/RegexCore"),
    .executableTarget(
      name: "RegexCoreTests",
      dependencies: ["RegexCore"],
      path: "Tests/RegexCoreTests"
    ),
    .executableTarget(
      name: "RegexLabApp",
      dependencies: ["RegexCore"],
      path: "Apps/RegexLabApp"
    ),
  ]
)
