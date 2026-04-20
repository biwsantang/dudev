// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "DudevShared",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
    ],
    products: [
        .library(name: "DudevShared", targets: ["DudevShared"]),
    ],
    targets: [
        .target(name: "DudevShared"),
    ]
)
