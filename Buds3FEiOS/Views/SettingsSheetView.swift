import SwiftUI

struct SettingsSheetView: View {
    @Bindable var coordinator: BudsDataCoordinator
    let onOpenDiagnostics: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var deviceNameDraft: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Live Activity & Widgets") {
                    Toggle(isOn: Binding(
                        get: { coordinator.settings.liveActivityEnabled },
                        set: { coordinator.setLiveActivityEnabled($0) }
                    )) {
                        Label("Dynamic Island & Live Activity", systemImage: "platter.filled.top.and.arrow.up.iphone")
                    }

                    Toggle(isOn: Binding(
                        get: { coordinator.settings.showCaseWhenAvailable },
                        set: { coordinator.setShowCaseWhenAvailable($0) }
                    )) {
                        Label("Show Charging Case", systemImage: "earbuds.case.fill")
                    }

                    Toggle(isOn: Binding(
                        get: { coordinator.settings.backgroundScanningEnabled },
                        set: { coordinator.setBackgroundScanningEnabled($0) }
                    )) {
                        Label("Background BLE Updates", systemImage: "antenna.radiowaves.left.and.right")
                    }
                }

                Section {
                    TextField("Device name (e.g. Galaxy Buds3 FE)", text: $deviceNameDraft)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .onSubmit {
                            coordinator.setTargetDeviceFilter(deviceNameDraft)
                        }

                    Button("Save Device Name") {
                        coordinator.setTargetDeviceFilter(deviceNameDraft)
                    }
                    .disabled(deviceNameDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    if !coordinator.audioMonitor.bluetoothOutputs.isEmpty {
                        ForEach(coordinator.audioMonitor.bluetoothOutputs) { output in
                            Button {
                                deviceNameDraft = output.name
                                coordinator.setTargetDeviceFilter(output.name)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(output.name)
                                            .foregroundStyle(.primary)
                                        Text(output.portType)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if output.isTargetBuds {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(BudsTheme.accentMint)
                                    }
                                }
                            }
                        }
                    }
                } header: {
                    Text("Target Earbuds")
                } footer: {
                    Text("If you renamed your Galaxy Buds3 FE in Bluetooth settings, enter that exact name or tap it above when connected.")
                }

                Section("Data & Diagnostics") {
                    Button {
                        onOpenDiagnostics()
                    } label: {
                        Label("Bluetooth Packet Diagnostics", systemImage: "waveform.path.ecg")
                    }

                    Button(role: .destructive) {
                        coordinator.clearHistory()
                    } label: {
                        Label("Clear Battery History", systemImage: "trash")
                    }
                    .disabled(coordinator.history.isEmpty)
                }

                Section("Compatibility Notes") {
                    Text("On stock iOS, third-party apps cannot open Classic Bluetooth RFCOMM sockets used by Samsung's Android app. Buds3FEiOS monitors your audio connection via AVAudioSession and reads standard BLE GATT Battery Service (0x180F), Fast Pair (0xFE2C), and Samsung lid-open broadcasts (0x0075).")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        coordinator.setTargetDeviceFilter(deviceNameDraft)
                        dismiss()
                    }
                }
            }
            .onAppear {
                deviceNameDraft = coordinator.settings.targetDeviceFilter
            }
        }
        .presentationDetents([.medium, .large])
    }
}
