import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}

/// Every custom color used by the app, resolved for the active appearance.
struct Palette {
    let isDark: Bool

    let background: Color
    let x: Color
    let o: Color
    let gold: Color

    let text: Color
    let textSecondary: Color
    let muted: Color
    let border: Color
    let borderStrong: Color

    let cellTop: Color
    let cellBottom: Color
    let cellBorder: Color
    let cellHoverTop: Color
    let cellHoverBottom: Color
    let cellHoverBorder: Color
    let cellShadow: Color
    let cellHoverShadow: Color

    let well: Color
    let wellBorder: Color
    let thumb: Color
    let thumbText: Color
    let segmentText: Color
    let iconFill: Color
    let iconFillHover: Color
    let chipActiveFill: Color
    let primaryButtonFill: Color
    let primaryButtonHoverFill: Color
    let primaryButtonText: Color
    let scoreRowFill: Color

    let panelColor: Color
    let panelSheen: Double
    let cardShadow: Color

    let ghostOpacity: Double
    let orbXOpacity: Double
    let orbOOpacity: Double

    init(colorScheme: ColorScheme) {
        let isDark = colorScheme == .dark
        self.isDark = isDark

        x = Color(hex: isDark ? 0xFF7A6B : 0xE35242)
        o = Color(hex: isDark ? 0x44D7C6 : 0x069183)
        gold = Color(hex: isDark ? 0xF3C66B : 0xBE841E)

        if isDark {
            background = Color(hex: 0x080A0F)
            text = Color(hex: 0xF5F2EB)
            textSecondary = Color(hex: 0xB8BECB)
            muted = Color(hex: 0x858D9E)

            border = Color.white.opacity(0.085)
            borderStrong = Color.white.opacity(0.16)

            cellTop = Color.white.opacity(0.07)
            cellBottom = Color.white.opacity(0.022)
            cellBorder = Color.white.opacity(0.08)
            cellHoverTop = Color.white.opacity(0.12)
            cellHoverBottom = Color.white.opacity(0.04)
            cellHoverBorder = Color.white.opacity(0.2)
            cellShadow = Color.black.opacity(0.35)
            cellHoverShadow = Color.black.opacity(0.45)

            well = Color.white.opacity(0.04)
            wellBorder = Color.white.opacity(0.055)
            thumb = Color(hex: 0xF5F2EB)
            thumbText = Color(hex: 0x0A0C11)
            segmentText = Color(hex: 0x98A0B1)
            iconFill = Color.white.opacity(0.045)
            iconFillHover = Color.white.opacity(0.1)
            chipActiveFill = Color.white.opacity(0.075)
            primaryButtonFill = Color(hex: 0xF5F2EB)
            primaryButtonHoverFill = Color.white
            primaryButtonText = Color(hex: 0x0A0C11)
            scoreRowFill = Color.white.opacity(0.032)

            panelColor = Color(hex: 0x12161F, opacity: 0.78)
            panelSheen = 0.055
            cardShadow = Color.black.opacity(0.55)

            ghostOpacity = 0.22
            orbXOpacity = 0.34
            orbOOpacity = 0.3
        } else {
            background = Color(hex: 0xF2EEE6)
            text = Color(hex: 0x171A22)
            textSecondary = Color(hex: 0x4F5664)
            muted = Color(hex: 0x6A7180)

            border = Color(hex: 0x181A23, opacity: 0.085)
            borderStrong = Color(hex: 0x181A23, opacity: 0.17)

            cellTop = Color.white.opacity(0.96)
            cellBottom = Color(hex: 0xF8F5EE, opacity: 0.8)
            cellBorder = Color(hex: 0x181A23, opacity: 0.075)
            cellHoverTop = Color.white
            cellHoverBottom = Color.white.opacity(0.92)
            cellHoverBorder = Color(hex: 0x181A23, opacity: 0.18)
            cellShadow = Color(.sRGB, red: 0.27, green: 0.2, blue: 0.12, opacity: 0.14)
            cellHoverShadow = Color(.sRGB, red: 0.27, green: 0.2, blue: 0.12, opacity: 0.22)

            well = Color(hex: 0x181A23, opacity: 0.05)
            wellBorder = Color(hex: 0x181A23, opacity: 0.06)
            thumb = Color(hex: 0x171A22)
            thumbText = Color(hex: 0xFFFAF1)
            segmentText = Color(hex: 0x696F7D)
            iconFill = Color.white.opacity(0.55)
            iconFillHover = Color.white.opacity(0.95)
            chipActiveFill = Color(hex: 0x181A23, opacity: 0.06)
            primaryButtonFill = Color(hex: 0x171A22)
            primaryButtonHoverFill = Color(hex: 0x090B10)
            primaryButtonText = Color(hex: 0xFFFAF1)
            scoreRowFill = Color(hex: 0x181A23, opacity: 0.035)

            panelColor = Color(hex: 0xFFFDF8, opacity: 0.72)
            panelSheen = 0.15
            cardShadow = Color(.sRGB, red: 0.29, green: 0.21, blue: 0.12, opacity: 0.2)

            ghostOpacity = 0.16
            orbXOpacity = 0.28
            orbOOpacity = 0.24
        }
    }
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Palette(colorScheme: .dark)
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

extension Player {
    func color(in palette: Palette) -> Color {
        self == .x ? palette.x : palette.o
    }
}

extension StatusTone {
    func color(in palette: Palette) -> Color {
        switch self {
        case .x:
            return palette.x
        case .o:
            return palette.o
        case .draw:
            return palette.muted
        }
    }
}

enum AppFont {
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("AvenirNext-DemiBold", size: size, relativeTo: style)
    }

    static func demibold(_ size: CGFloat, relativeTo style: Font.TextStyle = .headline) -> Font {
        .custom("AvenirNext-DemiBold", size: size, relativeTo: style)
    }

    static func bold(_ size: CGFloat, relativeTo style: Font.TextStyle = .caption) -> Font {
        .custom("AvenirNext-Bold", size: size, relativeTo: style)
    }

    static func medium(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("AvenirNext-Medium", size: size, relativeTo: style)
    }

    static func regular(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("AvenirNext-Regular", size: size, relativeTo: style)
    }
}
