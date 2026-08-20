// swift-tools-version: 5.8

import PackageDescription

let package = Package(
    name: "VibePet",
    platforms: [.macOS(.v12)],
    targets: [
        .executableTarget(
            name: "VibePet",
            resources: [.copy("Resources")]
        )
    ]
)
