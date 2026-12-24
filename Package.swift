// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CameraGuide",
    platforms: [
        .macOS(.v13),
        .iOS(.v17),
    ],
    products: [
        .library(name: "CameraGuideCore", targets: ["CameraGuideCore"]),
        .executable(name: "cameraguide-demo", targets: ["cameraguide-demo"]),
    ],
    targets: [
        .target(
            name: "CameraGuideCore",
            path: "Sources/CameraGuideCore",
            resources: [
                .process("Resources"),
            ]
        ),
        .executableTarget(
            name: "cameraguide-demo",
            dependencies: ["CameraGuideCore"],
            path: "Sources/cameraguide-demo"
        ),
        .testTarget(
            name: "CameraGuideCoreTests",
            dependencies: ["CameraGuideCore"],
            path: "Tests/CameraGuideCoreTests"
        ),
    ]
)
