import Testing
@testable import DesignSystem

@Suite("Design tokens")
struct TokenTests {
    @Test func brandColoursMatchThePlan() {
        #expect(Palette.canvas.light == RGBColor(hex: 0xF7F7F2))
        #expect(Palette.primary.light == RGBColor(hex: 0x263049))
        #expect(Palette.accent.light == RGBColor(hex: 0x7561A6))
        #expect(Palette.growth.light == RGBColor(hex: 0x619A83))
        #expect(Palette.improve.light == RGBColor(hex: 0xC49A61))
    }

    @Test func contrastMath() {
        let black = RGBColor(hex: 0x000000), white = RGBColor(hex: 0xFFFFFF)
        #expect(abs(black.contrastRatio(with: white) - 21) < 0.01)
        #expect(white.contrastRatio(with: white) == 1)
    }

    @Test func textPairsMeetWCAGAAInLightMode() {
        for pair in Palette.textPairs {
            let ratio = pair.foreground.light.contrastRatio(with: pair.background.light)
            #expect(ratio >= 4.5, "\(pair.name) light is \(ratio)")
        }
    }

    @Test func textPairsMeetWCAGAAInDarkMode() {
        for pair in Palette.textPairs {
            let ratio = pair.foreground.dark.contrastRatio(with: pair.background.dark)
            #expect(ratio >= 4.5, "\(pair.name) dark is \(ratio)")
        }
    }

    @Test func tapTargetIsAtLeast44Points() {
        #expect(Layout.minimumTapTarget >= 44)
        #expect(Layout.recordButtonSize >= Layout.minimumTapTarget)
    }
}
