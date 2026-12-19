import Foundation
import WidgetKit

public final class SharedStore: @unchecked Sendable {
    public static let shared = SharedStore()

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let lock = NSLock()
    private let maxHistoryEntries = 48

    private init() {
        if let groupDefaults = UserDefaults(suiteName: BudsAppGroupConfig.appGroupID) {
            self.defaults = groupDefaults
        } else {
            self.defaults = .standard
        }
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    public func loadState() -> BudsBatteryState {
        lock.lock()
        defer { lock.unlock() }
        guard
            let data = defaults.data(forKey: BudsAppGroupConfig.stateStorageKey),
            let decoded = try? decoder.decode(BudsBatteryState.self, from: data)
        else {
            return .disconnected
        }
        return decoded
    }

    public func saveState(_ state: BudsBatteryState, reloadWidgets: Bool = true) {
        lock.lock()
        let encoded = try? encoder.encode(state)
        if let encoded {
            defaults.set(encoded, forKey: BudsAppGroupConfig.stateStorageKey)
        }
        lock.unlock()

        if reloadWidgets {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    public func loadSettings() -> BudsUserSettings {
        lock.lock()
        defer { lock.unlock() }
        guard
            let data = defaults.data(forKey: BudsAppGroupConfig.settingsStorageKey),
            let decoded = try? decoder.decode(BudsUserSettings.self, from: data)
        else {
            return BudsUserSettings()
        }
        return decoded
    }

    public func saveSettings(_ settings: BudsUserSettings) {
        lock.lock()
        if let encoded = try? encoder.encode(settings) {
            defaults.set(encoded, forKey: BudsAppGroupConfig.settingsStorageKey)
        }
        lock.unlock()
    }

    public func loadHistory() -> [BudsBatteryReading] {
        lock.lock()
        defer { lock.unlock() }
        guard
            let data = defaults.data(forKey: BudsAppGroupConfig.historyStorageKey),
            let decoded = try? decoder.decode([BudsBatteryReading].self, from: data)
        else {
            return []
        }
        return decoded
    }

    public func appendHistory(from state: BudsBatteryState) {
        guard state.hasAnyBatteryData else { return }

        lock.lock()
        var current: [BudsBatteryReading] = []
        if
            let data = defaults.data(forKey: BudsAppGroupConfig.historyStorageKey),
            let decoded = try? decoder.decode([BudsBatteryReading].self, from: data)
        {
            current = decoded
        }

        let now = Date()
        if let last = current.last {
            let sameValues = last.leftPercent == state.leftPercent
                && last.rightPercent == state.rightPercent
                && last.casePercent == state.casePercent
                && last.combinedPercent == state.combinedPercent
            if sameValues && now.timeIntervalSince(last.timestamp) < 300 {
                lock.unlock()
                return
            }
        }

        current.append(
            BudsBatteryReading(
                timestamp: now,
                leftPercent: state.leftPercent,
                rightPercent: state.rightPercent,
                casePercent: state.casePercent,
                combinedPercent: state.combinedPercent
            )
        )
        if current.count > maxHistoryEntries {
            current.removeFirst(current.count - maxHistoryEntries)
        }
        if let encoded = try? encoder.encode(current) {
            defaults.set(encoded, forKey: BudsAppGroupConfig.historyStorageKey)
        }
        lock.unlock()
    }

    public func clearHistory() {
        lock.lock()
        defaults.removeObject(forKey: BudsAppGroupConfig.historyStorageKey)
        lock.unlock()
    }
}
