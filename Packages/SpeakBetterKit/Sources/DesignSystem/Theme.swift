#if canImport(SwiftUI)
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

extension RGBColor {
    var swiftUIColor: Color { Color(.sRGB, red: red, green: green, blue: blue, opacity: 1) }
    #if canImport(UIKit)
    var uiColor: UIColor { UIColor(red: red, green: green, blue: blue, alpha: 1) }
    #endif
}

extension ColorToken {
    /// Adapts automatically to light and dark mode.
    public var color: Color {
        #if canImport(UIKit)
        let light = light.uiColor, dark = dark.uiColor
        return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
        #else
        return light.swiftUIColor
        #endif
    }
}

extension Color {
    public static let sbCanvas = Palette.canvas.color
    public static let sbSurface = Palette.surface.color
    public static let sbPrimary = Palette.primary.color
    public static let sbSecondaryText = Palette.secondaryText.color
    public static let sbAccent = Palette.accent.color
    public static let sbOnAccent = Palette.onAccent.color
    public static let sbGrowth = Palette.growth.color
    public static let sbImprove = Palette.improve.color
    public static let sbSeparator = Palette.separator.color
}

// MARK: - Components

/// A rounded surface used for every card in the app.
public struct CardModifier: ViewModifier {
    public func body(content: Content) -> some View {
        content
            .padding(Spacing.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.sbSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Color.sbSeparator, lineWidth: 1)
            )
    }
}

extension View {
    public func sbCard() -> some View { modifier(CardModifier()) }

    /// Keeps text at a readable width on wide screens and centres it.
    public func sbReadableWidth() -> some View {
        frame(maxWidth: Layout.readableContentWidth).frame(maxWidth: .infinity)
    }

    /// Canvas background for whole screens.
    public func sbScreenBackground() -> some View {
        background(Color.sbCanvas.ignoresSafeArea())
    }
}

/// Filled button in the accent colour with a 44 point minimum height.
public struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.sbOnAccent)
            .frame(maxWidth: .infinity, minHeight: Layout.minimumTapTarget)
            .padding(.horizontal, Spacing.m)
            .background(Color.sbAccent.opacity(isEnabled ? 1 : 0.4), in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    public static var sbPrimary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

/// A status label that always pairs colour with a symbol and text.
public struct StatusBadge: View {
    public enum Tone: Sendable { case growth, improve, neutral }

    let text: String
    let symbol: String
    let tone: Tone

    public init(_ text: String, symbol: String, tone: Tone) {
        self.text = text
        self.symbol = symbol
        self.tone = tone
    }

    private var tint: Color {
        switch tone {
        case .growth: .sbGrowth
        case .improve: .sbImprove
        case .neutral: .sbSecondaryText
        }
    }

    public var body: some View {
        Label(text, systemImage: symbol)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.sbPrimary)
            .padding(.horizontal, Spacing.xs)
            .padding(.vertical, Spacing.xxs)
            .background(tint.opacity(0.22), in: Capsule())
            .overlay { Capsule().strokeBorder(tint, lineWidth: 1) }
    }
}

/// Section heading used on every tab.
public struct SectionHeader: View {
    let title: String
    let subtitle: String?

    public init(_ title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Text(title).font(.title3.weight(.semibold)).foregroundStyle(Color.sbPrimary)
            if let subtitle {
                Text(subtitle).font(.subheadline).foregroundStyle(Color.sbSecondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}
#endif
