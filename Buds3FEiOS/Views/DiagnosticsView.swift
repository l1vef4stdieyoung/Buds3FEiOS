import SwiftUI

struct DiagnosticsView: View {
    let bleManager: BudsBLEManager
    let audioMonitor: BluetoothAudioMonitor
    let state: BudsBatteryState

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Connection Summary") {
                    LabeledContent("Bluetooth", value: bleManager.bluetoothStateDescription)
                    LabeledContent("BLE Scanning", value: bleManager.isScanning ? "Active" : "Stopped")
                    LabeledContent("Audio Route Match", value: state.isAudioConnected ? "Connected" : "No")
                    LabeledContent("BLE Reachable", value: state.isBLEReachable ? "Yes" : "No")
                    LabeledContent("Telemetry Source", value: state.source.displayLabel)
                    if let len = bleManager.lastSamsungPayloadLength {
                        LabeledContent("Last 0x0075 Length", value: "\(len) bytes")
                    }
                }

                if !audioMonitor.bluetoothOutputs.isEmpty {
                    Section("Connected Audio Outputs") {
                        ForEach(audioMonitor.bluetoothOutputs) { output in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(output.name)
                                    Text(output.portType)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if output.isTargetBuds {
                                    Text("Matched")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(BudsTheme.accentMint)
                                }
                            }
                        }
                    }
                }

                Section("Nearby Relevant BLE Peripherals") {
                    if bleManager.discoveredDevices.isEmpty {
                        Text("No Samsung (0x0075), Fast Pair (0xFE2C), or Battery Service (0x180F) peripherals seen yet.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(bleManager.discoveredDevices) { device in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(device.name)
                                        .font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text("\(device.rssi) dBm")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }

                                if !device.serviceUUIDs.isEmpty {
                                    Text("Services: \(device.serviceUUIDs.joined(separator: ", "))")
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)
                                }
                                if let companyID = device.manufacturerCompanyID, let hex = device.manufacturerHex {
                                    Text("Mfg \(companyID): \(hex)")
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(BudsTheme.accentBlue)
                                        .textSelection(.enabled)
                                }
                                if let fp = device.fastPairHex {
                                    Text("FE2C: \(fp)")
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(BudsTheme.accentMint)
                                        .textSelection(.enabled)
                                }
                                if let gatt = device.gattBatterySummary {
                                    Text("GATT 0x2A19: \(gatt)")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.green)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                Section("Event Log") {
                    if bleManager.diagnosticLog.isEmpty {
                        Text("No log events yet.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(bleManager.diagnosticLog.enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                        }
                    }
                }
            }
            .navigationTitle("Diagnostics")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Clear") {
                        bleManager.clearDiagnostics()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
