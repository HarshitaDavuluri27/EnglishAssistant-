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
    targets: [
        .target(name: "Domain"),
        .target(name: "DesignSystem"),
        .target(
            name: "Features",
            dependencies: ["Domain", "DesignSystem"],
            // User-facing text: Resources/en.lproj/Localizable.strings, read through `Strings`.
            resources: [.process("Resources")]
        ),
        .target(
            name: "Infrastructure",
            dependencies: ["Domain"],
            // Apple audio and speech types are not yet fully Sendable-annotated,
            // so the adapters use Swift 5 mode. Domain and Features use Swift 6.
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(name: "DomainTests", dependencies: ["Domain"]),
        .testTarget(name: "DesignSystemTests", dependencies: ["DesignSystem"]),
        .testTarget(name: "FeaturesTests", dependencies: ["Features", "Domain"]),
        .testTarget(name: "InfrastructureTests", dependencies: ["Infrastructure", "Domain"]),
    ]
)
