// swift-tools-version: 6.2
import PackageDescription

// SpeakBetterKit holds everything except the thin app shell.
//
//  Domain          Pure Swift: entities, provider contracts, the recording state
//                  machine, speech metrics and learning rules. Imports Foundation only.
//  DesignSystem    Colour, spacing and type tokens plus a few shared SwiftUI components.
//  Features        Observable feature models and the SwiftUI screens for the five tabs.
//  Infrastructure  Apple adapters: AVFoundation recording and playback, Speech
//                  transcription and SwiftData persistence. The only module that
//                  touches vendor frameworks.
// SwiftLint runs on every target as a build tool plugin, so Xcode and `swift build`
// on a Mac show lint errors inline. The rules are in the repo's .swiftlint.yml.
// The plugin ships a macOS binary only, so Linux builds skip it.
#if os(macOS)
let lintDependencies: [Package.Dependency] = [
    .package(url: "https://github.com/SimplyDanny/SwiftLintPlugins", exact: "0.65.1"),
]
let lint: [Target.PluginUsage] = [.plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")]
#else
let lintDependencies: [Package.Dependency] = []
let lint: [Target.PluginUsage] = []
#endif

let package = Package(
    name: "SpeakBetterKit",
    defaultLocalization: "en",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "Domain", targets: ["Domain"]),
        .library(name: "DesignSystem", targets: ["DesignSystem"]),
        .library(name: "Features", targets: ["Features"]),
        .library(name: "Infrastructure", targets: ["Infrastructure"]),
    ],
    dependencies: lintDependencies,
    targets: [
        .target(name: "Domain", plugins: lint),
        .target(name: "DesignSystem", plugins: lint),
        .target(
            name: "Features",
            dependencies: ["Domain", "DesignSystem"],
            // User-facing text: Resources/en.lproj/Localizable.strings, read through `Strings`.
            resources: [.process("Resources")],
            plugins: lint
        ),
        .target(
            name: "Infrastructure",
            dependencies: ["Domain"],
            // Apple audio and speech types are not yet fully Sendable-annotated,
            // so the adapters use Swift 5 mode. Domain and Features use Swift 6.
            swiftSettings: [.swiftLanguageMode(.v5)],
            plugins: lint
        ),
        .testTarget(name: "DomainTests", dependencies: ["Domain"], plugins: lint),
        .testTarget(name: "DesignSystemTests", dependencies: ["DesignSystem"], plugins: lint),
        .testTarget(name: "FeaturesTests", dependencies: ["Features", "Domain"], plugins: lint),
        .testTarget(name: "InfrastructureTests", dependencies: ["Infrastructure", "Domain"], plugins: lint),
    ]
)
