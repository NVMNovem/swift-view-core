// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "swift-view-core",
    // Apple's `Observation`, which SwiftObservation re-exports outside Embedded Swift,
    // starts at these releases.
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
        .tvOS(.v17),
        .watchOS(.v10),
        .visionOS(.v1),
    ],
    products: [
        .library(name: "SwiftViewCore", targets: ["SwiftViewCore"]),
    ],
    traits: [
        .trait(
            name: "EmbeddedObservation",
            description: "Use swift-observation's own implementation instead of Apple's Observation on every platform, as Embedded Swift always does. For testing it on a host."
        ),
    ],
    dependencies: [
        // `@Observable` and `withObservationTracking` that also build in Embedded Swift.
        .package(
            url: "https://github.com/NVMNovem/swift-observation",
            from: "0.1.0",
            traits: [
                .defaults,
                .trait(name: "EmbeddedObservation", condition: .when(traits: ["EmbeddedObservation"])),
            ]
        ),
    ],
    targets: [
        // Renderer-neutral and Embedded-compatible: no Foundation, no existentials,
        // no View protocol. Each UI framework conforms these types to its own View.
        .target(
            name: "SwiftViewCore",
            dependencies: [.product(name: "SwiftObservation", package: "swift-observation")]
        ),
        .testTarget(name: "SwiftViewCoreTests", dependencies: ["SwiftViewCore"]),
    ]
)
