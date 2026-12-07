// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SmartIOT",
    platforms: [
        .macOS(.v14),
    ],
    targets: [
        .executableTarget(
            name: "SmartIOT",
            path: "Sources/SmartIOT",
            resources: [
                .process("Resources"),
            ]
        )
    ]
)
