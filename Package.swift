// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MetadataEraser",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "MetadataEraser", targets: ["MetadataEraser"]),
        .library(name: "EraserCore", targets: ["EraserCore"]),
    ],
    targets: [
        .target(name: "EraserCore"),
        .executableTarget(name: "MetadataEraser", dependencies: ["EraserCore"]),
        .testTarget(name: "EraserCoreTests", dependencies: ["EraserCore"]),
    ],
    swiftLanguageModes: [.v5]
)
