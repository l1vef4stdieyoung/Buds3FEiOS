import CoreBluetooth
import SwiftUI
import UIKit

struct DisconnectedView: View {
    let deviceName: String
    let bluetoothState: CBManagerState
    let isScanning: Bool
    let onScanAgain: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                Spacer(minLength: 28)

                // Dimmed artwork silhouette
                VStack(spacing: 14) {
                    HStack(spacing: 20) {
                        GalaxyBudFEView(side: .left, isHighlighted: false, size: 88)
                        GalaxyBudFEView(side: .right, isHighlighted: false, size: 88)
                    }
                    GalaxyBudsCaseView(isHighlighted: false, width: 72)
                }
                .padding(.vertical, 6)

                // Clear HIG empty-state messaging
                VStack(spacing: 10) {
                    Text("Buds aren't connected")
                        .font(.system(.title, design: .rounded, weight: .bold))
                        .multilineTextAlignment(.center)

                    Text(subtitleText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                }

                StatusPillView(
                    icon: statusIcon,
                    text: statusText,
                    tint: statusColor
                )

                // Quick setup steps card
                LiquidGlassSurface(cornerRadius: 28, padding: 20) {
                    VStack(alignment: .leading, spacing: 14) {
                        stepRow(number: "1", text: "Open your Galaxy Buds3 FE charging case or place them in your ears.")
                        stepRow(number: "2", text: "Connect them in iOS Settings › Bluetooth.")
                        stepRow(number: "3", text: "Buds3FEiOS switches automatically once they're detected.")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Native iOS 26 Glass actions
                GlassEffectContainer(spacing: 14) {
                    VStack(spacing: 12) {
                        Button {
                            openBluetoothSettings()
                        } label: {
                            Label("Open Bluetooth Settings", systemImage: "gear")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glassProminent)

                        Button {
                            onScanAgain()
                        } label: {
                            Label(isScanning ? "Scanning Nearby…" : "Scan Again", systemImage: "dot.radiowaves.left.and.right")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        }
                        .buttonStyle(.glass)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 96)
        }
        .scrollIndicators(.hidden)
    }

    private func stepRow(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.caption.bold())
                .frame(width: 24, height: 24)
                .background(Color.primary.opacity(0.10), in: Circle())
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var subtitleText: String {
        switch bluetoothState {
        case .poweredOff:
            return "Turn on Bluetooth to automatically detect your \(deviceName)."
        case .unauthorized:
            return "Allow Bluetooth access in Settings so Buds3FEiOS can look for your \(deviceName)."
        default:
            return "Waiting for \(deviceName) to connect. Battery stats appear here automatically."
        }
    }

    private var statusIcon: String {
        switch bluetoothState {
        case .poweredOff: return "bolt.horizontal.circle"
        case .unauthorized: return "lock.shield"
        case .poweredOn: return isScanning ? "antenna.radiowaves.left.and.right" : "pause.circle"
        default: return "hourglass"
        }
    }

    private var statusText: String {
        switch bluetoothState {
        case .poweredOff: return "Bluetooth Off"
        case .unauthorized: return "Bluetooth Permission Needed"
        case .poweredOn: return isScanning ? "Listening for Buds" : "Idle"
        default: return "Starting Bluetooth"
        }
    }

    private var statusColor: Color {
        switch bluetoothState {
        case .poweredOff, .unauthorized: return .orange
        case .poweredOn: return isScanning ? BudsTheme.accentBlue : .secondary
        default: return .secondary
        }
    }

    private func openBluetoothSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

#Preview("Disconnected") {
    ZStack {
        AmbientGlassBackdrop(isConnected: false)
        DisconnectedView(
            deviceName: "Galaxy Buds3 FE",
            bluetoothState: .poweredOn,
            isScanning: true,
            onScanAgain: {}
        )
    }
}
