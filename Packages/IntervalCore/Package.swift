// swift-tools-version: 6.0
// Purpose: manifest for IntervalCore, the pure Swift package holding all business logic.
// Implements: plan.md section 3 (repository layout) and section 4.1 (layers).
// Platforms include macOS so `swift test` runs on the Mac in seconds.

import PackageDescription

let package = Package(
  name: "IntervalCore",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "IntervalCore", targets: ["IntervalCore"])
  ],
  targets: [
    .target(
      name: "IntervalCore",
      swiftSettings: [.unsafeFlags(["-warnings-as-errors"])]
    ),
    .testTarget(
      name: "IntervalCoreTests",
      dependencies: ["IntervalCore"],
      resources: [.copy("Fixtures")],
      swiftSettings: [.unsafeFlags(["-warnings-as-errors"])]
    ),
  ]
)
