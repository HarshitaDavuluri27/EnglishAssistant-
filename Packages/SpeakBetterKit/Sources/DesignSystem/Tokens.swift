import Foundation

/// An sRGB colour with helpers for contrast checks. Pure Swift so it can be unit tested.
public struct RGBColor: Equatable, Hashable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(hex: UInt32) {
        red = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
    }

    /// WCAG 2 relative luminance.
    public var relativeLuminance: Double {
        func linear(_ c: Double) -> Double {
            c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// WCAG 2 contrast ratio, from 1 to 21.
    public func contrastRatio(with other: RGBColor) -> Double {
        let a = relativeLuminance, b = other.relativeLuminance
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }
}

/// A colour token with values for light and dark appearance.
public struct ColorToken: Equatable, Sendable {
    public let light: RGBColor
    public let dark: RGBColor

    public init(light: UInt32, dark: UInt32) {
        self.light = RGBColor(hex: light)
        self.dark = RGBColor(hex: dark)
    }
}

/// Colour tokens from the plan. Light values are the plan's brand colours:
/// canvas #F7F7F2, primary #263049, accent #7561A6, growth #619A83, improve #C49A61.
///
/// Growth and improve are for icons, bars and badges with a text label, not for
/// body text: colour is never the only status cue.
public enum Palette {
    public static let canvas = ColorToken(light: 0xF7F7F2, dark: 0x121419)
    public static let surface = ColorToken(light: 0xFFFFFF, dark: 0x1D2028)
    public static let primary = ColorToken(light: 0x263049, dark: 0xE6E8F0)
    public static let secondaryText = ColorToken(light: 0x5A6275, dark: 0xA9AEBD)
    public static let accent = ColorToken(light: 0x7561A6, dark: 0xA996DA)
    /// Text or icons placed on an accent fill.
    public static let onAccent = ColorToken(light: 0xFFFFFF, dark: 0x16122A)
    public static let growth = ColorToken(light: 0x619A83, dark: 0x7FC2A6)
    public static let improve = ColorToken(light: 0xC49A61, dark: 0xE0B67E)
    public static let separator = ColorToken(light: 0xE3E3DC, dark: 0x2C303A)

    /// Text and background pairs that must meet WCAG AA (4.5:1) in both modes.
    public static let textPairs: [(name: String, foreground: ColorToken, background: ColorToken)] = [
        ("primary on canvas", primary, canvas),
        ("primary on surface", primary, surface),
        ("secondary text on canvas", secondaryText, canvas),
        ("secondary text on surface", secondaryText, surface),
        ("on-accent on accent", onAccent, accent),
    ]
}

public enum Spacing {
    public static let xxs: Double = 4
    public static let xs: Double = 8
    public static let s: Double = 12
    public static let m: Double = 16
    public static let l: Double = 24
    public static let xl: Double = 32
}

public enum Radius {
    public static let card: Double = 16
    public static let control: Double = 12
}

public enum Layout {
    /// Apple's minimum tap target.
    public static let minimumTapTarget: Double = 44
    /// Longest comfortable line length for reading on wide screens such as an unfolded iPhone Duo.
    public static let readableContentWidth: Double = 680
    /// Size of the push-to-talk button.
    public static let recordButtonSize: Double = 96
}
