import SwiftUI

// The 27.2 SDK turns `State` into a macro that the CLT toolchain cannot expand; the type itself still works.
typealias LauncherState<Value> = SwiftUI.State<Value>

// Vodka Design Token System (ported from skuza-oss/vodka launcher/src/theme.css).
// Every surface, hairline divider, ink, control, and status indicator inherits from these tokens.
struct VodkaTheme: Equatable, Identifiable {
    let id: String
    let name: String
    let isDark: Bool
    let bg: Color
    let bgElevated: Color
    let surface: Color
    let surfaceHover: Color
    let border: Color
    let borderStrong: Color
    let fg: Color
    let fgMuted: Color
    let fgSubtle: Color
    let accent: Color
    let accentFg: Color
    let ok: Color
    let warn: Color
    let danger: Color

    var colorScheme: ColorScheme { isDark ? .dark : .light }

    static let ember = VodkaTheme(
        id: "ember", name: "Ember", isDark: true,
        bg: Color(hex: 0x0c0b0a), bgElevated: Color(hex: 0x141210),
        surface: Color(hex: 0x1c1917), surfaceHover: Color(hex: 0x26221f),
        border: Color(hex: 0x2a2522), borderStrong: Color(hex: 0x433b35),
        fg: Color(hex: 0xf5f2ee), fgMuted: Color(hex: 0xa89f96), fgSubtle: Color(hex: 0x736a62),
        accent: Color(hex: 0xf97316), accentFg: Color(hex: 0x140900),
        ok: Color(hex: 0x4ade80), warn: Color(hex: 0xfbbf24), danger: Color(hex: 0xf87171)
    )

    static let obsidian = VodkaTheme(
        id: "obsidian", name: "Obsidian", isDark: true,
        bg: Color(hex: 0x0c0c0c), bgElevated: Color(hex: 0x121212),
        surface: Color(hex: 0x181818), surfaceHover: Color(hex: 0x222222),
        border: Color(hex: 0x262626), borderStrong: Color(hex: 0x3e3e3e),
        fg: Color(hex: 0xf2f2f2), fgMuted: Color(hex: 0xa3a3a3), fgSubtle: Color(hex: 0x6e6e6e),
        accent: Color(hex: 0xf5f5f5), accentFg: Color(hex: 0x0c0c0c),
        ok: Color(hex: 0x7fa68a), warn: Color(hex: 0xbfa06c), danger: Color(hex: 0xbf7575)
    )

    static let paper = VodkaTheme(
        id: "paper", name: "Paper", isDark: false,
        bg: Color(hex: 0xf7f6f3), bgElevated: Color(hex: 0xfdfdfc),
        surface: Color(hex: 0xefede8), surfaceHover: Color(hex: 0xe5e2db),
        border: Color(hex: 0xdedbd4), borderStrong: Color(hex: 0xb5b0a6),
        fg: Color(hex: 0x141413), fgMuted: Color(hex: 0x52504c), fgSubtle: Color(hex: 0x827f78),
        accent: Color(hex: 0x141413), accentFg: Color(hex: 0xfdfdfc),
        ok: Color(hex: 0x3f6b4b), warn: Color(hex: 0x7e5b20), danger: Color(hex: 0x943d3d)
    )

    static let zinc = VodkaTheme(
        id: "zinc", name: "Zinc", isDark: true,
        bg: Color(hex: 0x18181b), bgElevated: Color(hex: 0x1f1f23),
        surface: Color(hex: 0x27272c), surfaceHover: Color(hex: 0x313138),
        border: Color(hex: 0x32323a), borderStrong: Color(hex: 0x4d4d59),
        fg: Color(hex: 0xf4f4f6), fgMuted: Color(hex: 0xa1a1aa), fgSubtle: Color(hex: 0x71717a),
        accent: Color(hex: 0xf4f4f6), accentFg: Color(hex: 0x18181b),
        ok: Color(hex: 0x7ea68d), warn: Color(hex: 0xc2a46e), danger: Color(hex: 0xc67d81)
    )

    static let chalk = VodkaTheme(
        id: "chalk", name: "Chalk", isDark: false,
        bg: Color(hex: 0xe6e6e4), bgElevated: Color(hex: 0xf0f0ee),
        surface: Color(hex: 0xdcdcd9), surfaceHover: Color(hex: 0xd0d0cc),
        border: Color(hex: 0xc4c4c0), borderStrong: Color(hex: 0x92928d),
        fg: Color(hex: 0x171717), fgMuted: Color(hex: 0x4a4a48), fgSubtle: Color(hex: 0x72726f),
        accent: Color(hex: 0x1a1a1a), accentFg: Color(hex: 0xf5f5f3),
        ok: Color(hex: 0x386144), warn: Color(hex: 0x755318), danger: Color(hex: 0x8c3838)
    )

    static let ink = VodkaTheme(
        id: "ink", name: "Ink", isDark: true,
        bg: Color(hex: 0x000000), bgElevated: Color(hex: 0x080808),
        surface: Color(hex: 0x111111), surfaceHover: Color(hex: 0x1d1d1d),
        border: Color(hex: 0x2c2c2c), borderStrong: Color(hex: 0x686868),
        fg: Color(hex: 0xffffff), fgMuted: Color(hex: 0xc2c2c2), fgSubtle: Color(hex: 0x808080),
        accent: Color(hex: 0xffffff), accentFg: Color(hex: 0x000000),
        ok: Color(hex: 0xffffff), warn: Color(hex: 0xb8b8b8), danger: Color(hex: 0xffffff)
    )

    static let all: [VodkaTheme] = [.ember, .obsidian, .paper, .zinc, .chalk, .ink]

    static func named(_ id: String) -> VodkaTheme {
        all.first { $0.id == id } ?? .ember
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0
        )
    }
}

private struct VodkaThemeKey: EnvironmentKey {
    static let defaultValue: VodkaTheme = .ember
}

extension EnvironmentValues {
    var vodkaTheme: VodkaTheme {
        get { self[VodkaThemeKey.self] }
        set { self[VodkaThemeKey.self] = newValue }
    }
}

struct Panel<Content: View>: View {
    @Environment(\.vodkaTheme) private var theme
    @ViewBuilder var content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12, content: content)
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.bgElevated, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(theme.border, lineWidth: 1))
    }
}

struct PrimaryButton: ButtonStyle {
    @Environment(\.vodkaTheme) private var theme
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13.5, weight: .semibold))
            .foregroundStyle(theme.accentFg)
            .padding(.horizontal, 18)
            .frame(height: 36)
            .background(
                theme.accent.opacity(!isEnabled ? 0.35 : configuration.isPressed ? 0.82 : 1.0),
                in: RoundedRectangle(cornerRadius: 8)
            )
    }
}

struct SecondaryButton: ButtonStyle {
    @Environment(\.vodkaTheme) private var theme
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(isEnabled ? theme.fg : theme.fgSubtle)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(
                configuration.isPressed ? theme.surfaceHover : theme.surface,
                in: RoundedRectangle(cornerRadius: 7)
            )
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(theme.border, lineWidth: 1))
    }
}

struct Hairline: View {
    @Environment(\.vodkaTheme) private var theme
    var body: some View {
        Rectangle().fill(theme.border).frame(height: 1)
    }
}
