// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "TalkTimerCorePackage",
  platforms: [
    .iOS(.v17),
    .macOS(.v14),
  ],
  products: [
    .library(name: "TalkTimerCore", targets: ["TalkTimerCore"]),
    .library(name: "TalkTimerCodec", targets: ["TalkTimerCodec"]),
  ],
  targets: [
    .target(
      name: "TalkTimerCore",
      path: "Sources/TalkTimerCore"
    ),
    .target(
      name: "TalkTimerCodec",
      path: "Sources/TalkTimerCodec"
    ),
    .testTarget(
      name: "TalkTimerCoreTests",
      dependencies: ["TalkTimerCore", "TalkTimerCodec"],
      path: "Tests/TalkTimerCoreTests"
    ),
  ]
)
