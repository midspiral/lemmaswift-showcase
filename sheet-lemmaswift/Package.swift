// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "CellSheet",
  platforms: [.macOS(.v14)],
  products: [
    .library(name: "SheetCore", targets: ["SheetCore"]),
    .executable(name: "SheetCoreTests", targets: ["SheetCoreTests"]),
    .executable(name: "CellSheetApp", targets: ["CellSheetApp"]),
  ],
  targets: [
    .target(
      name: "SheetCore",
      path: "Sources/SheetCore"
    ),
    .executableTarget(
      name: "SheetCoreTests",
      dependencies: ["SheetCore"],
      path: "Tests/SheetCoreTests"
    ),
    .executableTarget(
      name: "CellSheetApp",
      dependencies: ["SheetCore"],
      path: "Apps/CellSheetApp"
    ),
  ]
)
