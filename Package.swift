// swift-tools-version:5.9
// Only for testing the game rules (on any computer). The iPhone app is built from project.yml.
import PackageDescription

let package = Package(
    name: "TownCore",
    products: [.library(name: "TownCore", targets: ["TownCore"])],
    targets: [
        .target(name: "TownCore", path: "TownSimulator/Model"),
        .testTarget(name: "TownCoreTests", dependencies: ["TownCore"], path: "Tests/TownCoreTests"),
    ]
)
