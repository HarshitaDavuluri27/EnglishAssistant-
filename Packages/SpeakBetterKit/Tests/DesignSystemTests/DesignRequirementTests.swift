import Testing
@testable import DesignSystem

@Suite("Plan: design system supports dark mode and accessibility")
struct DesignRequirementTests {
    static let tokens: [(String, ColorToken)] = [
        ("canvas", Palette.canvas), ("surface", Palette.surface), ("primary", Palette.primary),
        ("secondaryText", Palette.secondaryText), ("accent", Palette.accent), ("onAccent", Palette.onAccent),
        ("growth", Palette.growth), ("improve", Palette.improve), ("separator", Palette.separator),
    ]

    @Test func everyColourHasADarkModeValue() {
        for (name, token) in Self.tokens {
            #expect(token.light != token.dark, "\(name) needs its own dark value")
        }
    }

    @Test func darkCanvasIsDarkAndLightCanvasIsLight() {
        #expect(Palette.canvas.dark.relativeLuminance < 0.05)
        #expect(Palette.canvas.light.relativeLuminance > 0.85)
    }

    @Test func statusColoursAreVisibleOnTheCanvas() {
        // Growth and improve are used for icons and outlines, which need 3:1 (WCAG non-text contrast)
        // in dark mode where they sit on a dark canvas.
        #expect(Palette.growth.dark.contrastRatio(with: Palette.canvas.dark) >= 3)
        #expect(Palette.improve.dark.contrastRatio(with: Palette.canvas.dark) >= 3)
    }

    @Test func spacingScaleIncreases() {
        let scale = [Spacing.xxs, Spacing.xs, Spacing.s, Spacing.m, Spacing.l, Spacing.xl]
        #expect(scale == scale.sorted())
        #expect(Set(scale).count == scale.count)
    }

    @Test func readableWidthSuitsWideScreens() {
        // Wide enough for a comfortable line on an unfolded iPhone Duo, narrow enough to read.
        #expect((500...800).contains(Layout.readableContentWidth))
    }

    @Test func hexParsing() {
        let c = RGBColor(hex: 0xFF8000)
        #expect(c.red == 1 && c.blue == 0)
        #expect(abs(c.green - 128.0 / 255) < 0.0001)
    }
}
