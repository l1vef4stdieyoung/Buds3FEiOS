import SwiftUI

struct BatteryGaugeView: View {
    let title: String
    let symbolName: String
    let percent: Int?
    let isCharging: Bool
    var size: CGFloat = 88

    var body: some View {
        let tint = BudsTheme.batteryColor(for: percent, isCharging: isCharging)
        let progress = Double(percent ?? 0) / 100.0

        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.10), lineWidth: 8)

                if percent != nil {
                    Circle()
                        .trim(from: 0, to: max(0.02, progress))
                        .stroke(
                            AngularGradient(
                                colors: [tint.opacity(0.75), tint],
                                center: .center,
                                startAngle: .degrees(0),
                                endAngle: .degrees(360 * progress)
                            ),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(duration: 0.65, bounce: 0.2), value: progress)
                }

                VStack(spacing: 2) {
                    if isCharging {
                        Image(systemName: "bolt.fill")
                            .font(.caption2.bold())
                            .foregroundStyle(tint)
                    }
                    if let percent {
                        Text("\(percent)%")
                            .font(.system(.title3, design: .rounded, weight: .bold))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                    } else {
                        Text("—")
                            .font(.system(.title3, design: .rounded, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(width: size, height: size)

            Label(title, systemImage: symbolName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) battery")
        .accessibilityValue(
            percent.map { "\($0) percent\(isCharging ? ", charging" : "")" } ?? "Unavailable"
        )
    }
}
