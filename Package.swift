// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "AppIconChanger",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "AppIconChanger", targets: ["AppIconChanger"])
    ],
    targets: [
        .executableTarget(
            name: "AppIconChanger",
            path: "Sources/AppIconChanger"
        )
    ]
)
