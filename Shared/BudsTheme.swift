import SwiftUI

public enum BudsTheme {
    public static func batteryColor(for percent: Int?, isCharging: Bool = false) -> Color {
        if isCharging {
            return Color(red: 0.20, green: 0.84, blue: 0.48)
        }
        guard let percent else {
            return Color.secondary
        }
        switch percent {
        case ...15:
            return Color(red: 1.0, green: 0.29, blue: 0.31)
        case 16...30:
            return Color(red: 1.0, green: 0.62, blue: 0.14)
        case 31...65:
            return Color(red: 0.22, green: 0.78, blue: 0.66)
        default:
            return Color(red: 0.20, green: 0.84, blue: 0.48)
        }
    }

    public static func batterySymbol(for percent: Int?, isCharging: Bool = false) -> String {
        if isCharging { return "battery.100percent.bolt" }
        guard let percent else { return "battery.0percent" }
        switch percent {
        case ...12: return "battery.0percent"
        case 13...37: return "battery.25percent"
        case 38...62: return "battery.50percent"
        case 63...87: return "battery.75percent"
        default: return "battery.100percent"
        }
    }

    public static let accentBlue = Color(red: 0.32, green: 0.64, blue: 1.0)
    public static let accentMint = Color(red: 0.22, green: 0.84, blue: 0.68)
    public static let accentIndigo = Color(red: 0.40, green: 0.44, blue: 0.98)
}

/// Adaptive ambient background placed *behind* the Liquid Glass control layer,
/// following Apple's iOS 26 HIG so glass refracts rich tonal depth.
public struct AmbientGlassBackdrop: View {
    public let isConnected: Bool
    public let isLowBattery: Bool

    @Environment(\.colorScheme) private var colorScheme

    public init(isConnected: Bool, isLowBattery: Bool = false) {
        self.isConnected = isConnected
        self.isLowBattery = isLowBattery
    }

    public var body: some View {
        let isDark = colorScheme == .dark
        ZStack {
            (isDark
                ? Color(red: 0.04, green: 0.05, blue: 0.09)
                : Color(red: 0.94, green: 0.96, blue: 0.99))
            .ignoresSafeArea()

            Circle()
                .fill(topGlowColor.opacity(isDark ? 0.42 : 0.34))
                .frame(width: 420, height: 420)
                .blur(radius: 95)
                .offset(x: -110, y: -250)

            Circle()
                .fill(secondaryGlowColor.opacity(isDark ? 0.32 : 0.26))
                .frame(width: 380, height: 380)
                .blur(radius: 100)
                .offset(x: 130, y: -90)

            Circle()
                .fill(bottomGlowColor.opacity(isDark ? 0.24 : 0.20))
                .frame(width: 460, height: 460)
                .blur(radius: 110)
                .offset(x: 20, y: 310)
        }
        .animation(.smooth(duration: 0.6), value: isConnected)
        .animation(.smooth(duration: 0.6), value: isLowBattery)
        .ignoresSafeArea()
    }

    private var topGlowColor: Color {
        if !isConnected { return Color(red: 0.38, green: 0.44, blue: 0.68) }
        if isLowBattery { return Color(red: 0.96, green: 0.36, blue: 0.28) }
        return Color(red: 0.16, green: 0.72, blue: 0.60)
    }

    private var secondaryGlowColor: Color {
        if !isConnected { return Color(red: 0.30, green: 0.36, blue: 0.56) }
        if isLowBattery { return Color(red: 0.94, green: 0.58, blue: 0.18) }
        return Color(red: 0.24, green: 0.52, blue: 0.98)
    }

    private var bottomGlowColor: Color {
        if !isConnected { return Color(red: 0.24, green: 0.28, blue: 0.42) }
        return Color(red: 0.34, green: 0.40, blue: 0.92)
    }
}
