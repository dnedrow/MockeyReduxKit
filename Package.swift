// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "MockeyReduxKit",
    platforms: [
        .iOS(.v18)
    ],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "MockeyReduxKit",
            targets: ["MockeyReduxKit"]
        ),
        .library(
            name: "MockeyReduxLib",
            targets: ["MockeyReduxLib"]
        ),
        .library(
            name: "MockeyReduxUI",
            targets: ["MockeyReduxUI"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/SimplyDanny/SwiftLintPlugins", from: "0.65.1")
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "MockeyReduxKit",
            dependencies: ["MockeyReduxLib", "MockeyReduxUI"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency")
            ],
            plugins: [
                .plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")
            ]
        ),
        .target(
            name: "MockeyReduxLib",
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency")
            ],
            plugins: [
                .plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")
            ]
        ),
        .target(
            name: "MockeyReduxUI",
            dependencies: ["MockeyReduxLib"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency")
            ],
            plugins: [
                .plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")
            ]
        ),
        .testTarget(
            name: "MockeyReduxLibTests",
            dependencies: ["MockeyReduxLib"],
            resources: [
                .copy("Fixtures")
            ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency")
            ],
        ),
        .testTarget(
            name: "MockeyReduxUITests",
            dependencies: ["MockeyReduxUI", "MockeyReduxLib"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency")
            ]
        )
    ]
)
