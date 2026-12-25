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
        .library(name: "Async Sequence", targets: ["Async Sequence"]),
        .library(name: "Async Sequence Clock", targets: ["Async Sequence Clock"]),
        .library(name: "Async Sequence Operators", targets: ["Async Sequence Operators"]),
    ],
    traits: [
        .trait(name: "Clock", description: "Async Sequence Clock: operators that depend on time, over Clock")
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/async", branch: "main", traits: ["Deque", "Dictionary", "Semaphore"]),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/clock", branch: "main"),
        .package(url: "https://github.com/rule-codes/either", branch: "main"),
        .package(url: "https://github.com/rule-codes/lock", branch: "main"),
        .package(url: "https://github.com/rule-codes/ownership", branch: "main"),
    ],
    targets: [
        .target(
            name: "Async Sequence",
            dependencies: [
                .product(name: "Async", package: "async"),
                .product(name: "Async Broadcast", package: "async"),
                .product(name: "Async Channel", package: "async"),
                .product(name: "Async Publication", package: "async"),
                .product(name: "Async Semaphore", package: "async"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Lock", package: "lock"),
                .product(name: "Ownership", package: "ownership"),
            ],
            path: "Sources/Async Sequence"
        ),
        .target(
            name: "Async Sequence Operators",
            dependencies: [
                .target(name: "Async Sequence"),
                .product(name: "Async Broadcast", package: "async"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Either", package: "either"),
                .target(name: "Async Sequence Clock", condition: .when(traits: ["Clock"])),
                .product(name: "Clock Concurrency", package: "clock", condition: .when(traits: ["Clock"])),
            ],
            path: "Sources/Async Sequence Operators"
        ),
        .target(
            name: "Async Sequence Clock",
            dependencies: [
                .target(name: "Async Sequence"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Clock"])),
                .product(name: "Clock Concurrency", package: "clock", condition: .when(traits: ["Clock"])),
            ],
            path: "Sources/Async Sequence Clock"
        ),
        .testTarget(
            name: "Async Sequence Tests",
            dependencies: [
                .product(name: "Async", package: "async"),
                .product(name: "Async Broadcast", package: "async"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Clock Concurrency", package: "clock", condition: .when(traits: ["Clock"])),
                .product(name: "Either", package: "either"),
                .product(name: "Ownership", package: "ownership"),
                .target(name: "Async Sequence"),
                .target(name: "Async Sequence Clock"),
                .target(name: "Async Sequence Operators"),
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
