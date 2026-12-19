import SwiftUI
import WidgetKit

struct BudsBatteryCircularWidget: Widget {
    let kind = BudsAppGroupConfig.widgetKindCircular

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BudsBatteryTimelineProvider()) { entry in
            CircularLockWidgetView(state: entry.state)
                .containerBackground(for: .widget) { Color.clear }
        }
        .configurationDisplayName("Buds Ring")
        .description("Compact Lock Screen battery gauge for Galaxy Buds3 FE.")
        .supportedFamilies([.accessoryCircular])
    }
}

struct BudsBatteryRectangularWidget: Widget {
    let kind = BudsAppGroupConfig.widgetKindRectangular

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BudsBatteryTimelineProvider()) { entry in
            RectangularLockWidgetView(state: entry.state)
                .containerBackground(for: .widget) { Color.clear }
        }
        .configurationDisplayName("Buds Status")
        .description("Shows L, R, and Case percentages on your Lock Screen.")
        .supportedFamilies([.accessoryRectangular])
    }
}

struct BudsBatteryInlineWidget: Widget {
    let kind = BudsAppGroupConfig.widgetKindInline

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BudsBatteryTimelineProvider()) { entry in
            InlineLockWidgetView(state: entry.state)
                .containerBackground(for: .widget) { Color.clear }
        }
        .configurationDisplayName("Buds Inline")
        .description("Single-line battery readout above the Lock Screen clock.")
        .supportedFamilies([.accessoryInline])
    }
}

private struct CircularLockWidgetView: View {
    let state: BudsBatteryState

    var body: some View {
        if state.isConnected, let percent = state.primaryPercent {
            Gauge(value: Double(percent), in: 0...100) {
                Image(systemName: "earbuds")
            } currentValueLabel: {
                Text("\(percent)")
                    .font(.system(.body, design: .rounded, weight: .bold))
                    .monospacedDigit()
            }
            .gaugeStyle(.accessoryCircular)
            .widgetAccentable()
        } else if state.isConnected {
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 1) {
                    Image(systemName: "earbuds")
                        .font(.system(size: 16, weight: .semibold))
                    Text("ON")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                }
            }
        } else {
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "earbuds")
                    .font(.system(size: 18, weight: .regular))
                    .opacity(0.55)
            }
        }
    }
}

private struct RectangularLockWidgetView: View {
    let state: BudsBatteryState

    var body: some View {
        if state.isConnected {
            VStack(alignment: .leading, spacing: 3) {
                Label(state.deviceName, systemImage: "earbuds")
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .widgetAccentable()

                if state.hasIndividualPercentages {
                    HStack(spacing: 8) {
                        lockStat("L", state.leftPercent)
                        lockStat("R", state.rightPercent)
                        lockStat("C", state.casePercent)
                    }
                    .font(.caption2.monospacedDigit())
                } else if let combined = state.combinedPercent {
                    ProgressView(value: Double(combined), total: 100)
                        .tint(.primary)
                    Text("\(combined)% · \(state.source.shortLabel)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                } else {
                    Text("Audio connected")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("No BLE battery data yet")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Label("Buds Offline", systemImage: "earbuds")
                    .font(.caption.weight(.semibold))
                Text("Not connected")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func lockStat(_ label: String, _ value: Int?) -> some View {
        HStack(spacing: 2) {
            Text(label)
                .fontWeight(.bold)
            Text(value.map { "\($0)%" } ?? "—")
        }
    }
}

private struct InlineLockWidgetView: View {
    let state: BudsBatteryState

    var body: some View {
        if state.isConnected, let percent = state.primaryPercent {
            Label("Buds \(percent)%", systemImage: "earbuds")
        } else if state.isConnected {
            Label("Buds Connected", systemImage: "earbuds")
        } else {
            Label("Buds Offline", systemImage: "earbuds")
        }
    }
}

#Preview("Circular", as: .accessoryCircular) {
    BudsBatteryCircularWidget()
} timeline: {
    BudsBatteryEntry(date: .now, state: .previewConnected)
    BudsBatteryEntry(date: .now, state: .disconnected)
}

#Preview("Rectangular", as: .accessoryRectangular) {
    BudsBatteryRectangularWidget()
} timeline: {
    BudsBatteryEntry(date: .now, state: .previewConnected)
    BudsBatteryEntry(date: .now, state: .disconnected)
}

#Preview("Inline", as: .accessoryInline) {
    BudsBatteryInlineWidget()
} timeline: {
    BudsBatteryEntry(date: .now, state: .previewConnected)
}
