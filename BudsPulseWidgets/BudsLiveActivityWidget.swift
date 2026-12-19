import ActivityKit
import SwiftUI
import WidgetKit

struct BudsLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: BudsActivityAttributes.self) { context in
            LockScreenBannerView(
                deviceName: context.attributes.deviceName,
                content: context.state
            )
            .activityBackgroundTint(Color.black.opacity(0.65))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.deviceName, systemImage: "earbuds")
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .foregroundStyle(BudsTheme.accentMint)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    if let primary = context.state.primaryPercent {
                        Text("\(primary)%")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(BudsTheme.batteryColor(for: primary))
                    } else {
                        Text("ON")
                            .font(.caption.bold())
                            .foregroundStyle(BudsTheme.accentMint)
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    if context.state.leftPercent != nil || context.state.rightPercent != nil || context.state.casePercent != nil {
                        HStack(spacing: 18) {
                            islandMetric("L", context.state.leftPercent, charging: context.state.isLeftCharging)
                            islandMetric("R", context.state.rightPercent, charging: context.state.isRightCharging)
                            islandMetric("Case", context.state.casePercent, charging: context.state.isCaseCharging)
                        }
                        .padding(.top, 4)
                    } else {
                        Text("Connected via \(context.state.sourceLabel)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } compactLeading: {
                Image(systemName: "earbuds")
                    .foregroundStyle(BudsTheme.batteryColor(for: context.state.primaryPercent))
            } compactTrailing: {
                if let primary = context.state.primaryPercent {
                    Text("\(primary)%")
                        .font(.caption2.bold().monospacedDigit())
                        .foregroundStyle(BudsTheme.batteryColor(for: primary))
                } else {
                    Text("ON")
                        .font(.caption2.bold())
                        .foregroundStyle(BudsTheme.accentMint)
                }
            } minimal: {
                Image(systemName: "earbuds")
                    .foregroundStyle(BudsTheme.batteryColor(for: context.state.primaryPercent))
            }
        }
    }

    private func islandMetric(_ label: String, _ value: Int?, charging: Bool) -> some View {
        HStack(spacing: 4) {
            if charging {
                Image(systemName: "bolt.fill")
                    .font(.caption2)
                    .foregroundStyle(BudsTheme.accentMint)
            }
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value.map { "\($0)%" } ?? "—")
                .font(.caption.bold().monospacedDigit())
                .foregroundStyle(.white)
        }
    }
}

private struct LockScreenBannerView: View {
    let deviceName: String
    let content: BudsActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "earbuds")
                .font(.title3)
                .foregroundStyle(BudsTheme.batteryColor(for: content.primaryPercent))

            VStack(alignment: .leading, spacing: 2) {
                Text(deviceName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Text(summaryLine)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.75))
            }

            Spacer()

            if let primary = content.primaryPercent {
                Text("\(primary)%")
                    .font(.title3.bold().monospacedDigit())
                    .foregroundStyle(BudsTheme.batteryColor(for: primary))
            } else {
                Text("Connected")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(BudsTheme.accentMint)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var summaryLine: String {
        var parts: [String] = []
        if let l = content.leftPercent { parts.append("L \(l)%") }
        if let r = content.rightPercent { parts.append("R \(r)%") }
        if let c = content.casePercent { parts.append("Case \(c)%") }
        if !parts.isEmpty {
            return parts.joined(separator: " · ")
        }
        return "Connected · \(content.sourceLabel)"
    }
}
