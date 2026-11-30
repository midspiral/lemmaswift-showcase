// swift-tools-version: 6.1
import PackageDescription

let package = Package(
  name: "QuotaLemmaSwift",
  platforms: [.macOS(.v14)],
  products: [
    .library(name: "QuotaCore", targets: ["QuotaCore"]),
  ],
  targets: [
    .target(name: "QuotaCore", path: "Sources/QuotaCore"),
    .executableTarget(name: "QuotaTests", dependencies: ["QuotaCore"], path: "Tests/QuotaTests"),
  ],
  swiftLanguageModes: [.v6]
)
