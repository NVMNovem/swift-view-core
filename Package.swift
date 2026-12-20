// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "swift-view-core",
    products: [
        .library(name: "SwiftViewCore", targets: ["SwiftViewCore"]),
    ],
    targets: [
        // Renderer-neutral and Embedded-compatible: no Foundation, no existentials,
        // no View protocol. Each UI framework conforms these types to its own View.
        .target(name: "SwiftViewCore"),
        .testTarget(name: "SwiftViewCoreTests", dependencies: ["SwiftViewCore"]),
    ]
)
