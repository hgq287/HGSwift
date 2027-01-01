// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AppModules",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "Domain", targets: ["Domain"]),
        .library(name: "Core", targets: ["Core"]),
        .library(name: "Data", targets: ["Data"]),
        .library(name: "DesignSystem", targets: ["DesignSystem"]),
        .library(name: "AuthFeature", targets: ["AuthFeature"]),
        .library(name: "HomeFeature", targets: ["HomeFeature"]),
        .library(name: "SettingsFeature", targets: ["SettingsFeature"]),
        .library(name: "AppShared", targets: ["AppShared"])
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift.git", .upToNextMinor(from: "7.12.1"))
    ],
    targets: [
        // Pure business rules and models. No external dependencies.
        .target(
            name: "Domain",
            dependencies: []
        ),

        // Shared infrastructure: config, logging, and networking.
        .target(
            name: "Core",
            dependencies: ["Domain"]
        ),

        // Data layer: DTOs, local SQLite storage, Keychain, and repositories.
        .target(
            name: "Data",
            dependencies: [
                "Domain",
                "Core",
                .product(name: "GRDB", package: "GRDB.swift")
            ]
        ),

        // Shared UI tokens and reusable SwiftUI components.
        .target(
            name: "DesignSystem",
            dependencies: []
        ),

        // Feature modules depend only on Domain, Core, and DesignSystem (never Data).
        .target(
            name: "AuthFeature",
            dependencies: ["Domain", "Core", "DesignSystem"]
        ),
        .target(
            name: "HomeFeature",
            dependencies: ["Domain", "Core", "DesignSystem"]
        ),
        .target(
            name: "SettingsFeature",
            dependencies: ["Domain", "Core", "DesignSystem"]
        ),

        // Composition root shared by iOS and macOS app targets.
        .target(
            name: "AppShared",
            dependencies: [
                "Domain",
                "Core",
                "Data",
                "DesignSystem",
                "AuthFeature",
                "HomeFeature",
                "SettingsFeature"
            ]
        ),

        // Unit tests
        .testTarget(
            name: "DomainTests",
            dependencies: ["Domain"]
        ),
        .testTarget(
            name: "CoreTests",
            dependencies: ["Core", "Domain"]
        ),
        .testTarget(
            name: "DataTests",
            dependencies: ["Data", "Core", "Domain"]
        ),
        .testTarget(
            name: "FeaturesTests",
            dependencies: ["AuthFeature", "HomeFeature", "SettingsFeature", "Domain", "Core"]
        )
    ]
)
