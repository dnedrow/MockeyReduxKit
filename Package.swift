// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

// `@preconcurrency` is required here. The static properties below hold values of types that are not `Sendable`,
// such as `Product` and `Target`, and the Swift 6 language mode refuses that without the attribute.
@preconcurrency import PackageDescription

let package = Package(
    name: "MockeyReduxKit",
    platforms: [.iOS(.v18)],
    products: [.mockeyReduxKit, .deviceMockeyLib, .deviceMockey],
    dependencies: [.swiftLintPlugins],
    targets: [
        .mockeyReduxKit,
        .deviceMockeyLib,
        .deviceMockey,
        .Tests.deviceMockeyLib,
        .Tests.deviceMockey
    ]
)

// MARK: - Products

// Products define the executables and libraries a package produces, making them visible to other packages.
private extension Product {
    static let mockeyReduxKit = library(name: .mockeyReduxKit, targets: [.mockeyReduxKit])
    static let deviceMockeyLib = library(name: .deviceMockeyLib, targets: [.deviceMockeyLib])
    static let deviceMockey = library(name: .deviceMockey, targets: [.deviceMockey])
}

// MARK: - Targets

// Targets are the basic building blocks of a package, defining a module or a test suite.
// Targets can depend on other targets in this package and products from dependencies.
private extension Target {
    static let mockeyReduxKit = target(
        name: .mockeyReduxKit,
        dependencies: [.deviceMockeyLib, .deviceMockey],
        swiftSettings: [.approachableConcurrency],
        plugins: [.swiftLint]
    )

    static let deviceMockeyLib = target(
        name: .deviceMockeyLib,
        swiftSettings: [.approachableConcurrency],
        plugins: [.swiftLint]
    )

    static let deviceMockey = target(
        name: .deviceMockey,
        dependencies: [.deviceMockeyLib],
        swiftSettings: [.approachableConcurrency],
        plugins: [.swiftLint]
    )

    enum Tests {
        static let deviceMockeyLib = testTarget(
            name: .Tests.deviceMockeyLib,
            dependencies: [.deviceMockeyLib],
            resources: [.copy("Fixtures")],
            swiftSettings: [.approachableConcurrency]
        )

        static let deviceMockey = testTarget(
            name: .Tests.deviceMockey,
            dependencies: [.deviceMockey, .deviceMockeyLib, .mockeyReduxKit],
            swiftSettings: [.approachableConcurrency]
        )
    }
}

// MARK: - Target Dependencies

private extension Target.Dependency {
    static let mockeyReduxKit = byName(name: .mockeyReduxKit)
    static let deviceMockeyLib = byName(name: .deviceMockeyLib)
    static let deviceMockey = byName(name: .deviceMockey)
}

// MARK: - Swift Settings

private extension SwiftSetting {
    static let approachableConcurrency = enableUpcomingFeature("ApproachableConcurrency")
}

// MARK: - Plugins

private extension Target.PluginUsage {
    static let swiftLint = plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")
}

// MARK: - String Constants

private extension String {
    static let mockeyReduxKit = "MockeyReduxKit"
    static let deviceMockeyLib = "DeviceMockeyLib"
    static let deviceMockey = "DeviceMockey"

    enum Tests {
        static let deviceMockeyLib = "DeviceMockeyLibTests"
        static let deviceMockey = "DeviceMockeyTests"
    }
}

// MARK: - Package Dependencies

private extension Package.Dependency {
    // `Package.Dependency` is spelled out on purpose. A bare `package(url:from:)` makes the compiler look at the
    // constant `package` at the top of the file, which needs this property, and report a circular reference.
    static let swiftLintPlugins = Package.Dependency.package(
        url: "https://github.com/SimplyDanny/SwiftLintPlugins",
        from: "0.65.1"
    )
}
