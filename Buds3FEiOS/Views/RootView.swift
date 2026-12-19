import SwiftUI

struct RootView: View {
    @Bindable var coordinator: BudsDataCoordinator
    @State private var showingSettings = false
    @State private var showingDiagnostics = false
    @Namespace private var glassNamespace

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientGlassBackdrop(
                    isConnected: coordinator.state.isConnected,
                    isLowBattery: coordinator.state.isLowBattery
                )

                Group {
                    if coordinator.state.isConnected {
                        ConnectedDashboardView(
                            state: coordinator.state,
                            history: coordinator.history,
                            showCase: coordinator.settings.showCaseWhenAvailable,
                            onOpenDiagnostics: { showingDiagnostics = true }
                        )
                        .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    } else {
                        DisconnectedView(
                            deviceName: coordinator.settings.targetDeviceFilter,
                            bluetoothState: coordinator.bleManager.bluetoothState,
                            isScanning: coordinator.bleManager.isScanning,
                            onScanAgain: {
                                Task { await coordinator.manualRefresh() }
                            }
                        )
                        .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    }
                }
                .animation(.spring(duration: 0.55, bounce: 0.16), value: coordinator.state.isConnected)
            }
            .navigationTitle(coordinator.state.isConnected ? coordinator.state.deviceName : "Buds3FEiOS")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingDiagnostics = true
                    } label: {
                        Image(systemName: "waveform.path.ecg")
                    }
                    .accessibilityLabel("Bluetooth Diagnostics")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .safeAreaInset(edge: .bottom) {
                floatingControlBar
                    .padding(.bottom, 8)
            }
            .sheet(isPresented: $showingSettings) {
                SettingsSheetView(
                    coordinator: coordinator,
                    onOpenDiagnostics: {
                        showingSettings = false
                        showingDiagnostics = true
                    }
                )
            }
            .sheet(isPresented: $showingDiagnostics) {
                DiagnosticsView(
                    bleManager: coordinator.bleManager,
                    audioMonitor: coordinator.audioMonitor,
                    state: coordinator.state
                )
            }
        }
    }

    private var floatingControlBar: some View {
        GlassEffectContainer(spacing: 14) {
            HStack(spacing: 12) {
                Button {
                    Task { await coordinator.manualRefresh() }
                } label: {
                    HStack(spacing: 8) {
                        if coordinator.isRefreshing {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                        Text(coordinator.isRefreshing ? "Scanning…" : "Refresh")
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.glass)
                .glassEffectID("refreshControl", in: glassNamespace)
                .disabled(coordinator.isRefreshing)

                Button {
                    coordinator.setLiveActivityEnabled(!coordinator.settings.liveActivityEnabled)
                } label: {
                    HStack(spacing: 6) {
                        Image(
                            systemName: coordinator.settings.liveActivityEnabled
                                ? "platter.filled.top.and.arrow.up.iphone"
                                : "platter.2.filled.iphone"
                        )
                        Text(coordinator.settings.liveActivityEnabled ? "Live On" : "Live Off")
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.glass)
                .tint(coordinator.settings.liveActivityEnabled ? BudsTheme.accentMint : .secondary)
                .glassEffectID("liveActivityControl", in: glassNamespace)
                .accessibilityLabel("Toggle Live Activity")
            }
        }
    }
}

#Preview("Connected") {
    RootView(coordinator: BudsDataCoordinator())
}
