// swift-tools-version: 5.10

import PackageDescription

let package = Package(
  name: "ColorLens",
  platforms: [
    .macOS(.v13)
  ],
  products: [
    .library(name: "ColorLensCore", targets: ["ColorLensCore"]),
    .executable(name: "ColorLens", targets: ["ColorLens"]),
  ],
  targets: [
    .target(
      name: "ColorLensCore"
    ),
    .executableTarget(
      name: "ColorLens",
      dependencies: ["ColorLensCore"],
      linkerSettings: [
        .linkedFramework("AppKit"),
        .linkedFramework("Carbon"),
        .linkedFramework("CoreGraphics"),
        .linkedFramework("CoreMedia"),
        .linkedFramework("CoreVideo"),
        .linkedFramework("ScreenCaptureKit"),
      ]
    ),
    .testTarget(
      name: "ColorLensCoreTests",
      dependencies: ["ColorLensCore"]
    ),
  ]
)
