// swift-tools-version:5.9
// Only for testing the game rules (on any computer). The iPhone app is built from project.yml.
import PackageDescription

let package = Package(
    name: "WorldsCore",
    products: [.library(name: "WorldsCore", targets: ["WorldsCore"])],
    targets: [
        .target(name: "WorldsCore", path: "LittleWorlds/Model"),
        .testTarget(name: "WorldsCoreTests", dependencies: ["WorldsCore"], path: "Tests/WorldsCoreTests"),
    ]
)
