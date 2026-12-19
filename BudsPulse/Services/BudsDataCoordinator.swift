import Foundation
import Observation
import WidgetKit

@MainActor
@Observable
public final class BudsDataCoordinator {
    public private(set) var state: BudsBatteryState
    public private(set) var history: [BudsBatteryReading]
    public private(set) var settings: BudsUserSettings
    public private(set) var isRefreshing: Bool = false

    public let audioMonitor = BluetoothAudioMonitor()
    public let bleManager = BudsBLEManager()

    @ObservationIgnored
    private let liveActivityController = LiveActivityController()
    @ObservationIgnored
    private let store = SharedStore.shared
    @ObservationIgnored
    private var hasStarted = false

    public init() {
        self.state = SharedStore.shared.loadState()
        self.history = SharedStore.shared.loadHistory()
        self.settings = SharedStore.shared.loadSettings()
    }

    public func start() {
        guard !hasStarted else { return }
        hasStarted = true

        audioMonitor.onRouteChanged = { [weak self] connected, deviceName in
            self?.handleAudioRouteChange(connected: connected, deviceName: deviceName)
        }

        bleManager.onTelemetryUpdate = { [weak self] update in
            self?.applyBLEUpdate(update)
        }

        bleManager.onPeripheralDisconnected = { [weak self] in
            self?.handleBLEDisconnect()
        }

        audioMonitor.start(targetFilter: settings.targetDeviceFilter)
        bleManager.start(
            targetFilter: settings.targetDeviceFilter,
            backgroundEnabled: settings.backgroundScanningEnabled
        )
        syncExternalSurfaces()
    }

    public func handleScenePhase(isActive: Bool) {
        bleManager.setBackgroundMode(!isActive)
        if isActive {
            audioMonitor.refresh()
            bleManager.pollConnectedBatteryPeripherals()
        }
    }

    public func manualRefresh() async {
        isRefreshing = true
        audioMonitor.refresh()
        bleManager.restartScan()
        try? await Task.sleep(for: .milliseconds(900))
        isRefreshing = false
    }

    public func setLiveActivityEnabled(_ enabled: Bool) {
        settings.liveActivityEnabled = enabled
        store.saveSettings(settings)
        liveActivityController.sync(state: state, enabled: enabled)
    }

    public func setBackgroundScanningEnabled(_ enabled: Bool) {
        settings.backgroundScanningEnabled = enabled
        store.saveSettings(settings)
        bleManager.updateSettings(targetFilter: settings.targetDeviceFilter, backgroundEnabled: enabled)
    }

    public func setShowCaseWhenAvailable(_ show: Bool) {
        settings.showCaseWhenAvailable = show
        store.saveSettings(settings)
    }

    public func setTargetDeviceFilter(_ filter: String) {
        let trimmed = filter.trimmingCharacters(in: .whitespacesAndNewlines)
        settings.targetDeviceFilter = trimmed.isEmpty ? BudsAppGroupConfig.defaultTargetName : trimmed
        store.saveSettings(settings)
        audioMonitor.updateTargetFilter(settings.targetDeviceFilter)
        bleManager.updateSettings(
            targetFilter: settings.targetDeviceFilter,
            backgroundEnabled: settings.backgroundScanningEnabled
        )
    }

    public func clearHistory() {
        store.clearHistory()
        history = []
    }

    private func handleAudioRouteChange(connected: Bool, deviceName: String?) {
        var next = state
        next.isAudioConnected = connected

        if connected {
            if let deviceName, !deviceName.isEmpty {
                next.deviceName = deviceName
            }
            if next.source == .none {
                next.source = .audioRouteOnly
            }
            next.lastUpdated = Date()
            bleManager.pollConnectedBatteryPeripherals()
        } else if !next.isBLEReachable {
            next = BudsBatteryState(
                deviceName: settings.targetDeviceFilter,
                isAudioConnected: false,
                isBLEReachable: false,
                source: .none,
                lastUpdated: Date()
            )
        }

        commitState(next)
    }

    private func applyBLEUpdate(_ update: BLETelemetryUpdate) {
        var next = state
        if let name = update.deviceName, !name.isEmpty {
            next.deviceName = name
        }
        next.isBLEReachable = update.isBLEReachable
        if let lidOpen = update.isCaseLidOpen {
            next.isCaseLidOpen = lidOpen
        }
        if let left = update.leftPercent { next.leftPercent = left }
        if let right = update.rightPercent { next.rightPercent = right }
        if let casePct = update.casePercent { next.casePercent = casePct }
        if let combined = update.combinedPercent { next.combinedPercent = combined }
        if let leftChg = update.isLeftCharging { next.isLeftCharging = leftChg }
        if let rightChg = update.isRightCharging { next.isRightCharging = rightChg }
        if let caseChg = update.isCaseCharging { next.isCaseCharging = caseChg }
        if let rssi = update.rssi { next.rssi = rssi }

        // Prefer richer telemetry labels over audio-route-only
        if update.source != .none && (next.source == .none || next.source == .audioRouteOnly || update.source == .gattBatteryService || update.source == .bleFastPair) {
            next.source = update.source
        }

        next.lastUpdated = Date()
        next.lastBLEAdvertisementAt = Date()

        commitState(next)
    }

    private func handleBLEDisconnect() {
        var next = state
        next.isBLEReachable = false
        next.rssi = nil

        if !next.isAudioConnected {
            next = BudsBatteryState(
                deviceName: settings.targetDeviceFilter,
                isAudioConnected: false,
                isBLEReachable: false,
                source: .none,
                lastUpdated: Date()
            )
        } else {
            next.source = .audioRouteOnly
            next.lastUpdated = Date()
        }

        commitState(next)
    }

    private func commitState(_ next: BudsBatteryState) {
        let changedSignificantly = next.isConnected != state.isConnected
            || next.leftPercent != state.leftPercent
            || next.rightPercent != state.rightPercent
            || next.casePercent != state.casePercent
            || next.combinedPercent != state.combinedPercent
            || next.isLeftCharging != state.isLeftCharging
            || next.isRightCharging != state.isRightCharging
            || next.isCaseCharging != state.isCaseCharging
            || next.isCaseLidOpen != state.isCaseLidOpen

        state = next
        store.saveState(next, reloadWidgets: changedSignificantly)

        if next.hasAnyBatteryData {
            store.appendHistory(from: next)
            history = store.loadHistory()
        }

        if changedSignificantly {
            syncExternalSurfaces()
        }
    }

    private func syncExternalSurfaces() {
        WidgetCenter.shared.reloadAllTimelines()
        liveActivityController.sync(state: state, enabled: settings.liveActivityEnabled)
    }
}
