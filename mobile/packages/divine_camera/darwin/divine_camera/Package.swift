// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "divine_camera",
  platforms: [
    .iOS("16.0"),
    .macOS("13.0"),
  ],
  products: [
    .library(name: "divine-camera", targets: ["divine_camera"]),
  ],
  dependencies: [],
  targets: [
    // Objective-C, because Swift cannot catch the exceptions AVFoundation
    // raises for an unsupported configuration.
    .target(
      name: "divine_camera_objc",
      publicHeadersPath: "include"
    ),
    .target(
      name: "divine_camera",
      dependencies: ["divine_camera_objc"],
      resources: [
        .process("Resources"),
      ]
    ),
  ]
)
