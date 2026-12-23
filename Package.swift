// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "async-sequence",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Async Sequence", targets: ["Async Sequence"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/async", branch: "main", traits: ["Clock"]),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/either", branch: "main"),
    ],
    targets: [
        .target(
            name: "Async Sequence",
            dependencies: [
                .product(name: "Async", package: "async"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Either", package: "either"),
            ],
            path: "Sources/Async Sequence"
        ),
        .testTarget(
            name: "Async Sequence Tests",
            dependencies: [
                .product(name: "Async", package: "async"),
                .product(name: "Async Stream", package: "async"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Either", package: "either"),
                .target(name: "Async Sequence"),
            ],
            path: "Tests/Async Sequence Tests"
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
