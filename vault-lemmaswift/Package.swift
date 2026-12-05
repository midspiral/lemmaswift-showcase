// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "VaultLemmaSwift",
  platforms: [.macOS(.v14)],
  products: [
    .library(name: "VaultCore", targets: ["VaultCore"]),
    .executable(name: "VaultCoreTests", targets: ["VaultCoreTests"]),
    .executable(name: "SealedVaultApp", targets: ["SealedVaultApp"]),
  ],
  targets: [
    .target(name: "VaultCore", path: "Sources/VaultCore"),
    .executableTarget(
      name: "VaultCoreTests",
      dependencies: ["VaultCore"],
      path: "Tests/VaultCoreTests"
    ),
    .executableTarget(
      name: "SealedVaultApp",
      dependencies: ["VaultCore"],
      path: "Apps/SealedVaultApp"
    ),
  ]
)
