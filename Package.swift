// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "NaveeCompanion",
    platforms: [
        .iOS(.v15),
        .macOS(.v12)
    ],
    products: [
        .library(name: "NaveeCore", targets: ["NaveeCore"]),
        .library(name: "NaveeCompanion", targets: ["NaveeCompanion"])
    ],
    targets: [
        .target(
            name: "NaveeCore",
            path: "Sources/NaveeCore"
        ),
        .target(
            name: "NaveeCompanion",
            dependencies: ["NaveeCore"],
            path: "Sources/NaveeCompanion"
        ),
        .testTarget(
            name: "NaveeCoreTests",
            dependencies: ["NaveeCore"],
            path: "Tests/NaveeCoreTests"
        )
    ]
)
