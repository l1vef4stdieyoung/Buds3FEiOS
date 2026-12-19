import Charts
import SwiftUI

struct ConnectedDashboardView: View {
    let state: BudsBatteryState
    let history: [BudsBatteryReading]
    let showCase: Bool
    let onOpenDiagnostics: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Status pill row
                HStack(spacing: 10) {
                    StatusPillView(
                        icon: "dot.radiowaves.left.and.right",
                        text: state.isCaseLidOpen ? "Lid Open" : "Connected",
                        tint: BudsTheme.accentMint
                    )

                    if let rssi = state.rssi {
                        StatusPillView(
                            icon: signalSymbol(for: rssi),
                            text: "\(rssi) dBm",
                            tint: BudsTheme.accentBlue
                        )
                    } else {
                        StatusPillView(
                            icon: "antenna.radiowaves.left.and.right",
                            text: state.source.shortLabel,
                            tint: BudsTheme.accentBlue
                        )
                    }
                }
                .padding(.top, 8)

                // Hero Buds 3 FE Artwork
                heroArtworkSection

                // Battery Gauges (Liquid Glass surface)
                batteryMetricsCard

                // When connected over Classic audio without BLE battery bytes, be transparent & helpful
                if !state.hasAnyBatteryData {
                    audioOnlyNoticeCard
                }

                // Recent Battery History chart (when readings exist)
                if history.count >= 2 {
                    batteryHistoryCard
                }

                // Metadata strip
                if let lastUpdated = state.lastUpdated {
                    Text("Updated \(lastUpdated, style: .relative) ago · \(state.source.displayLabel)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 8)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 88)
        }
        .scrollIndicators(.hidden)
    }

    private var heroArtworkSection: some View {
        VStack(spacing: 14) {
            HStack(spacing: 18) {
                GalaxyBudFEView(
                    side: .left,
                    isHighlighted: true,
                    accentColor: BudsTheme.batteryColor(for: state.leftPercent ?? state.primaryPercent, isCharging: state.isLeftCharging),
                    size: 92
                )

                GalaxyBudFEView(
                    side: .right,
                    isHighlighted: true,
                    accentColor: BudsTheme.batteryColor(for: state.rightPercent ?? state.primaryPercent, isCharging: state.isRightCharging),
                    size: 92
                )
            }

            if showCase {
                GalaxyBudsCaseView(
                    isHighlighted: state.casePercent != nil || state.isCaseLidOpen,
                    isLidOpen: state.isCaseLidOpen,
                    accentColor: BudsTheme.batteryColor(for: state.casePercent, isCharging: state.isCaseCharging),
                    width: 78
                )
            }

            if let primary = state.primaryPercent {
                Text("\(primary)%")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .accessibilityLabel("Primary battery \(primary) percent")
            } else {
                Text("Audio Connected")
                    .font(.system(.title2, design: .rounded, weight: .semibold))
                    .foregroundStyle(.primary)
            }
        }
        .padding(.vertical, 8)
    }

    private var batteryMetricsCard: some View {
        LiquidGlassSurface(cornerRadius: 30, padding: 20) {
            if state.hasIndividualPercentages {
                HStack(spacing: 0) {
                    BatteryGaugeView(
                        title: "Left",
                        symbolName: "l.circle.fill",
                        percent: state.leftPercent,
                        isCharging: state.isLeftCharging,
                        size: 82
                    )
                    .frame(maxWidth: .infinity)

                    BatteryGaugeView(
                        title: "Right",
                        symbolName: "r.circle.fill",
                        percent: state.rightPercent,
                        isCharging: state.isRightCharging,
                        size: 82
                    )
                    .frame(maxWidth: .infinity)

                    if showCase {
                        BatteryGaugeView(
                            title: "Case",
                            symbolName: "earbuds.case.fill",
                            percent: state.casePercent,
                            isCharging: state.isCaseCharging,
                            size: 82
                        )
                        .frame(maxWidth: .infinity)
                    }
                }
            } else {
                HStack(spacing: 18) {
                    BatteryGaugeView(
                        title: "Earbuds",
                        symbolName: "earbuds",
                        percent: state.combinedPercent,
                        isCharging: state.isAnyCharging,
                        size: 92
                    )

                    VStack(alignment: .leading, spacing: 6) {
                        Text(state.combinedPercent != nil ? "Combined Level" : "Awaiting BLE Battery")
                            .font(.headline)

                        Text(
                            state.combinedPercent != nil
                                ? "Read from the standard Bluetooth Low Energy Battery Service (0x180F)."
                                : "Your buds are routed for audio. Open the case near your iPhone or pull down to rescan for BLE battery packets."
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var audioOnlyNoticeCard: some View {
        LiquidGlassSurface(cornerRadius: 24, padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Label("About Galaxy Buds3 FE on iOS", systemImage: "info.circle")
                    .font(.subheadline.weight(.semibold))

                Text("Samsung encrypts passive BLE battery broadcasts on Buds3-series earbuds, so exact Left/Right/Case percentages only appear if your firmware exposes standard GATT Battery Service (0x180F) or Fast Pair data. You can also check the built-in iOS Batteries widget.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Button {
                    onOpenDiagnostics()
                } label: {
                    Label("Inspect Live BLE Packets", systemImage: "waveform.path.ecg")
                        .font(.footnote.weight(.semibold))
                }
                .buttonStyle(.glass)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var batteryHistoryCard: some View {
        LiquidGlassSurface(cornerRadius: 28, padding: 18) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Battery Trend", systemImage: "chart.xyaxis.line")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("\(history.count) samples")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Chart {
                    ForEach(history) { sample in
                        if let value = sample.bestPercent {
                            LineMark(
                                x: .value("Time", sample.timestamp),
                                y: .value("Percent", value)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(BudsTheme.accentMint)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))

                            AreaMark(
                                x: .value("Time", sample.timestamp),
                                y: .value("Percent", value)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [BudsTheme.accentMint.opacity(0.32), .clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                        }
                    }
                }
                .chartYScale(domain: 0...100)
                .chartYAxis {
                    AxisMarks(values: [0, 50, 100]) { value in
                        AxisValueLabel {
                            if let intVal = value.as(Int.self) {
                                Text("\(intVal)%").font(.caption2)
                            }
                        }
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
                            .foregroundStyle(Color.primary.opacity(0.12))
                    }
                }
                .frame(height: 130)
            }
        }
    }

    private func signalSymbol(for rssi: Int) -> String {
        switch rssi {
        case -60...0: return "wifi"
        case -78 ..< -60: return "wifi.exclamationmark"
        default: return "antenna.radiowaves.left.and.right.slash"
        }
    }
}

#Preview("Connected Sample") {
    ZStack {
        AmbientGlassBackdrop(isConnected: true)
        ConnectedDashboardView(
            state: .previewConnected,
            history: [
                BudsBatteryReading(timestamp: Date().addingTimeInterval(-3600), leftPercent: 95, rightPercent: 94, casePercent: 70),
                BudsBatteryReading(timestamp: Date().addingTimeInterval(-2400), leftPercent: 92, rightPercent: 90, casePercent: 68),
                BudsBatteryReading(timestamp: Date().addingTimeInterval(-1200), leftPercent: 89, rightPercent: 86, casePercent: 66),
                BudsBatteryReading(timestamp: Date(), leftPercent: 86, rightPercent: 82, casePercent: 64)
            ],
            showCase: true,
            onOpenDiagnostics: {}
        )
    }
}
