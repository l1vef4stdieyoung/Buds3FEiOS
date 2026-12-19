import SwiftUI
import WidgetKit

struct BudsBatterySmallWidget: Widget {
    let kind = BudsAppGroupConfig.widgetKindSmall

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BudsBatteryTimelineProvider()) { entry in
            SmallWidgetView(state: entry.state)
                .containerBackground(for: .widget) {
                    WidgetAmbientBackground(isConnected: entry.state.isConnected, isLow: entry.state.isLowBattery)
                }
        }
        .configurationDisplayName("Buds Battery")
        .description("At-a-glance Galaxy Buds3 FE connection and battery status.")
        .supportedFamilies([.systemSmall])
    }
}

struct BudsBatteryMediumWidget: Widget {
    let kind = BudsAppGroupConfig.widgetKindMedium

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BudsBatteryTimelineProvider()) { entry in
            MediumWidgetView(state: entry.state)
                .containerBackground(for: .widget) {
                    WidgetAmbientBackground(isConnected: entry.state.isConnected, isLow: entry.state.isLowBattery)
                }
        }
        .configurationDisplayName("Buds Detail")
        .description("Shows Left, Right, and Case battery levels for your Galaxy Buds3 FE.")
        .supportedFamilies([.systemMedium])
    }
}

private struct WidgetAmbientBackground: View {
    let isConnected: Bool
    let isLow: Bool
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let isDark = colorScheme == .dark
        LinearGradient(
            colors: !isConnected
                ? (isDark
                    ? [Color(red: 0.08, green: 0.09, blue: 0.14), Color(red: 0.05, green: 0.06, blue: 0.10)]
                    : [Color(red: 0.93, green: 0.95, blue: 0.99), Color(red: 0.87, green: 0.90, blue: 0.96)])
                : isLow
                    ? (isDark
                        ? [Color(red: 0.18, green: 0.09, blue: 0.08), Color(red: 0.08, green: 0.06, blue: 0.09)]
                        : [Color(red: 1.0, green: 0.94, blue: 0.92), Color(red: 0.98, green: 0.89, blue: 0.85)])
                    : (isDark
                        ? [Color(red: 0.05, green: 0.12, blue: 0.15), Color(red: 0.06, green: 0.08, blue: 0.14)]
                        : [Color(red: 0.90, green: 0.98, blue: 0.96), Color(red: 0.89, green: 0.93, blue: 0.99)]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

private struct SmallWidgetView: View {
    let state: BudsBatteryState
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "earbuds")
                    .font(.headline)
                    .foregroundStyle(state.isConnected ? BudsTheme.batteryColor(for: state.primaryPercent, isCharging: state.isAnyCharging) : .secondary)
                    .widgetAccentable()
                Spacer()
                if state.isConnected {
                    Circle()
                        .fill(BudsTheme.accentMint)
                        .frame(width: 8, height: 8)
                }
            }

            Spacer(minLength: 0)

            if state.isConnected {
                if let primary = state.primaryPercent {
                    WidgetRingGauge(
                        percent: primary,
                        isCharging: state.isAnyCharging,
                        size: 56
                    )
                    .widgetAccentable()
                } else {
                    Text("Connected")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(state.deviceName)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                    Text(state.primaryPercent != nil ? state.source.shortLabel : "Audio active")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Not Connected")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .lineLimit(2)
                    Text("Open case to link")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .opacity(renderingMode == .fullColor ? 1.0 : 0.96)
    }
}

private struct MediumWidgetView: View {
    let state: BudsBatteryState

    var body: some View {
        if state.isConnected {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(state.deviceName, systemImage: "earbuds")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .widgetAccentable()
                    Spacer()
                    Text(state.source.shortLabel)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.primary.opacity(0.08), in: Capsule())
                }

                if state.hasIndividualPercentages {
                    HStack(spacing: 0) {
                        WidgetDeviceColumn(title: "L", percent: state.leftPercent, isCharging: state.isLeftCharging, symbol: "l.circle.fill")
                        WidgetDeviceColumn(title: "R", percent: state.rightPercent, isCharging: state.isRightCharging, symbol: "r.circle.fill")
                        WidgetDeviceColumn(title: "Case", percent: state.casePercent, isCharging: state.isCaseCharging, symbol: "earbuds.case.fill")
                    }
                } else {
                    HStack(spacing: 16) {
                        if let combined = state.combinedPercent {
                            WidgetRingGauge(percent: combined, isCharging: state.isAnyCharging, size: 64)
                                .widgetAccentable()
                        } else {
                            GalaxyBudFEView(side: .left, isHighlighted: true, size: 48)
                            GalaxyBudFEView(side: .right, isHighlighted: true, size: 48)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(state.combinedPercent != nil ? "Combined Battery" : "Connected for Audio")
                                .font(.headline)
                            Text(
                                state.combinedPercent != nil
                                    ? "Live BLE GATT reading"
                                    : "Open Buds3FEiOS near your buds to scan for BLE telemetry."
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                        }
                        Spacer()
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
            HStack(spacing: 18) {
                HStack(spacing: 6) {
                    GalaxyBudFEView(side: .left, isHighlighted: false, size: 52)
                    GalaxyBudFEView(side: .right, isHighlighted: false, size: 52)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Buds aren't connected")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                    Text("Connect \(state.deviceName) in Bluetooth Settings to view live battery levels.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}

private struct WidgetDeviceColumn: View {
    let title: String
    let percent: Int?
    let isCharging: Bool
    let symbol: String

    var body: some View {
        VStack(spacing: 6) {
            WidgetRingGauge(percent: percent, isCharging: isCharging, size: 54)
                .widgetAccentable()
            Label(title, systemImage: symbol)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct WidgetRingGauge: View {
    let percent: Int?
    let isCharging: Bool
    let size: CGFloat

    var body: some View {
        let tint = BudsTheme.batteryColor(for: percent, isCharging: isCharging)
        let progress = Double(percent ?? 0) / 100.0

        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.14), lineWidth: 5.5)

            if percent != nil {
                Circle()
                    .trim(from: 0, to: max(0.03, progress))
                    .stroke(tint, style: StrokeStyle(lineWidth: 5.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }

            if let percent {
                VStack(spacing: 0) {
                    if isCharging {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(tint)
                    }
                    Text("\(percent)")
                        .font(.system(size: size * 0.28, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }
            } else {
                Text("—")
                    .font(.system(size: size * 0.28, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
    }
}

#Preview("Small", as: .systemSmall) {
    BudsBatterySmallWidget()
} timeline: {
    BudsBatteryEntry(date: .now, state: .previewConnected)
    BudsBatteryEntry(date: .now, state: .disconnected)
}

#Preview("Medium", as: .systemMedium) {
    BudsBatteryMediumWidget()
} timeline: {
    BudsBatteryEntry(date: .now, state: .previewConnected)
    BudsBatteryEntry(date: .now, state: .disconnected)
}
