// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "WheelDirection",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "WheelDirection"),
        .testTarget(name: "WheelDirectionTests", dependencies: ["WheelDirection"])
    ]
)
