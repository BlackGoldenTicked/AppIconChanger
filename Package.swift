// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Miso",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Miso", targets: ["Miso"])
    ],
    targets: [
        .executableTarget(
            name: "Miso",
            path: "Sources/Miso"
        )
    ]
)
