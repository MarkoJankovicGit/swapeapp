import SwiftUI

// All colors, fonts and sizes of the brand live here. Screens never use literal colors.

nonisolated extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }

    /// A color that switches between the Paper (light) and Ink (dark) themes.
    static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { @Sendable trait in
            let hex = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
                           green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255,
                           alpha: 1)
        })
    }
}

enum Brand {
    // Surfaces
    static let paper = Color.adaptive(0xF7F6F1, 0x14120E)
    static let surface = Color.adaptive(0xFFFFFF, 0x1F1C16)
    static let ink = Color.adaptive(0x1D1A14, 0xF4F2EA)
    static let inkOnInk = Color.adaptive(0xF7F6F1, 0x14120E) // text on a solid ink button
    static let secondary = Color.adaptive(0x6B665C, 0xA39E92)
    static let rule = Color.adaptive(0x1D1A14, 0xF4F2EA).opacity(0.12)

    // Accents
    static let highlighter = Color(hex: 0xFFE25A)
    static let highlighterSoft = Color(hex: 0xFFE25A, alpha: 0.35)
    static let pen = Color.adaptive(0x3A54B5, 0x8FA3F0)
    static let signal = Color(hex: 0xE5372B)
    static let ok = Color(hex: 0x34C759)

    // Video scenes (always dark or always paper, independent of theme)
    static let videoDark = Color(hex: 0x1B1915)
    static let videoPaper = Color(hex: 0xF7F6F1)
    static let videoInk = Color(hex: 0x1D1A14)
    static let videoWhite = Color(hex: 0xF7F6F1)
}

enum Fonts {
    /// Apple's New York serif.
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
    static func serifItalic(_ size: CGFloat) -> Font {
        .system(size: size, weight: .regular, design: .serif).italic()
    }
    /// SF Pro, used in small letter-spaced caps.
    static func label(_ size: CGFloat = 12, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    /// Handwriting for Mark's pen notes.
    static func pen(_ size: CGFloat = 20) -> Font {
        .custom("Noteworthy-Light", size: size)
    }
}

enum Metrics {
    static let margin: CGFloat = 24
    static let buttonHeight: CGFloat = 54
    static let buttonRadius: CGFloat = 14
    static let cardRadius: CGFloat = 20
    static let sheetRadius: CGFloat = 28
}
