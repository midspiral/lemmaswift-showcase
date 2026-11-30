// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "LedgerExchange",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "LedgerCore", targets: ["LedgerCore"]),
    .executable(name: "TradingBlotterApp", targets: ["TradingBlotterApp"]),
  ],
  targets: [
    .target(name: "LedgerCore"),
    .executableTarget(name: "TradingBlotterApp", dependencies: ["LedgerCore"]),
    .executableTarget(name: "LedgerCoreTests", dependencies: ["LedgerCore"]),
  ]
)
