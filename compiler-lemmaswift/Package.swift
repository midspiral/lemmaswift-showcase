// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "VerifiedCompiler",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "CompilerCore", targets: ["CompilerCore"]),
    .executable(name: "CompilerLabApp", targets: ["CompilerLabApp"]),
  ],
  targets: [
    .target(name: "CompilerCore"),
    .executableTarget(name: "CompilerLabApp", dependencies: ["CompilerCore"]),
    .executableTarget(name: "CompilerCoreTests", dependencies: ["CompilerCore"]),
  ]
)
