import Foundation

public enum BatteryDataSource: String, Codable, Sendable {
    case none = "none"
    case audioRouteOnly = "audio_route"
    case gattBatteryService = "gatt_battery"
    case bleFastPair = "ble_fast_pair"
    case bleSamsungPacket = "ble_samsung"

    public var displayLabel: String {
        switch self {
        case .none:
            return "No Signal"
        case .audioRouteOnly:
            return "Bluetooth Audio"
        case .gattBatteryService:
            return "BLE Battery Service"
        case .bleFastPair:
            return "Fast Pair Broadcast"
        case .bleSamsungPacket:
            return "Samsung BLE"
        }
    }

    public var shortLabel: String {
        switch self {
        case .none:
            return "Offline"
        case .audioRouteOnly:
            return "Audio"
        case .gattBatteryService:
            return "GATT"
        case .bleFastPair:
            return "Fast Pair"
        case .bleSamsungPacket:
            return "BLE"
        }
    }
}

public struct BudsBatteryReading: Codable, Equatable, Sendable, Identifiable {
    public var id: UUID
    public var timestamp: Date
    public var leftPercent: Int?
    public var rightPercent: Int?
    public var casePercent: Int?
    public var combinedPercent: Int?

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        leftPercent: Int? = nil,
        rightPercent: Int? = nil,
        casePercent: Int? = nil,
        combinedPercent: Int? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.leftPercent = leftPercent
        self.rightPercent = rightPercent
        self.casePercent = casePercent
        self.combinedPercent = combinedPercent
    }

    public var bestPercent: Int? {
        if let combinedPercent { return combinedPercent }
        let values = [leftPercent, rightPercent].compactMap { $0 }
        guard !values.isEmpty else { return casePercent }
        return values.min()
    }
}

public struct BudsBatteryState: Codable, Equatable, Sendable {
    public var deviceName: String
    public var isAudioConnected: Bool
    public var isBLEReachable: Bool
    public var isCaseLidOpen: Bool
    public var leftPercent: Int?
    public var rightPercent: Int?
    public var casePercent: Int?
    public var combinedPercent: Int?
    public var isLeftCharging: Bool
    public var isRightCharging: Bool
    public var isCaseCharging: Bool
    public var rssi: Int?
    public var source: BatteryDataSource
    public var lastUpdated: Date?
    public var lastBLEAdvertisementAt: Date?

    public init(
        deviceName: String = BudsAppGroupConfig.defaultTargetName,
        isAudioConnected: Bool = false,
        isBLEReachable: Bool = false,
        isCaseLidOpen: Bool = false,
        leftPercent: Int? = nil,
        rightPercent: Int? = nil,
        casePercent: Int? = nil,
        combinedPercent: Int? = nil,
        isLeftCharging: Bool = false,
        isRightCharging: Bool = false,
        isCaseCharging: Bool = false,
        rssi: Int? = nil,
        source: BatteryDataSource = .none,
        lastUpdated: Date? = nil,
        lastBLEAdvertisementAt: Date? = nil
    ) {
        self.deviceName = deviceName
        self.isAudioConnected = isAudioConnected
        self.isBLEReachable = isBLEReachable
        self.isCaseLidOpen = isCaseLidOpen
        self.leftPercent = leftPercent
        self.rightPercent = rightPercent
        self.casePercent = casePercent
        self.combinedPercent = combinedPercent
        self.isLeftCharging = isLeftCharging
        self.isRightCharging = isRightCharging
        self.isCaseCharging = isCaseCharging
        self.rssi = rssi
        self.source = source
        self.lastUpdated = lastUpdated
        self.lastBLEAdvertisementAt = lastBLEAdvertisementAt
    }

    public var isConnected: Bool {
        isAudioConnected || isBLEReachable
    }

    public var hasIndividualPercentages: Bool {
        leftPercent != nil || rightPercent != nil || casePercent != nil
    }

    public var hasAnyBatteryData: Bool {
        hasIndividualPercentages || combinedPercent != nil
    }

    public var primaryPercent: Int? {
        let buds = [leftPercent, rightPercent].compactMap { $0 }
        if !buds.isEmpty {
            return buds.min()
        }
        return combinedPercent ?? casePercent
    }

    public var displayPercentText: String {
        guard isConnected, let value = primaryPercent else {
            return "—"
        }
        return "\(value)%"
    }

    public var isAnyCharging: Bool {
        isLeftCharging || isRightCharging || isCaseCharging
    }

    public var isLowBattery: Bool {
        guard isConnected, let primaryPercent else { return false }
        return primaryPercent <= 20
    }

    public static let disconnected = BudsBatteryState()

    public static let previewConnected = BudsBatteryState(
        deviceName: "Galaxy Buds3 FE",
        isAudioConnected: true,
        isBLEReachable: true,
        isCaseLidOpen: false,
        leftPercent: 86,
        rightPercent: 82,
        casePercent: 64,
        combinedPercent: 82,
        isLeftCharging: false,
        isRightCharging: false,
        isCaseCharging: true,
        rssi: -52,
        source: .gattBatteryService,
        lastUpdated: Date(),
        lastBLEAdvertisementAt: Date()
    )

    public static let previewAudioOnly = BudsBatteryState(
        deviceName: "Galaxy Buds3 FE",
        isAudioConnected: true,
        isBLEReachable: false,
        isCaseLidOpen: false,
        leftPercent: nil,
        rightPercent: nil,
        casePercent: nil,
        combinedPercent: nil,
        rssi: nil,
        source: .audioRouteOnly,
        lastUpdated: Date(),
        lastBLEAdvertisementAt: nil
    )
}

public struct BudsUserSettings: Codable, Equatable, Sendable {
    public var targetDeviceFilter: String
    public var liveActivityEnabled: Bool
    public var backgroundScanningEnabled: Bool
    public var showCaseWhenAvailable: Bool
    public var lowBatteryThreshold: Int

    public init(
        targetDeviceFilter: String = BudsAppGroupConfig.defaultTargetName,
        liveActivityEnabled: Bool = true,
        backgroundScanningEnabled: Bool = true,
        showCaseWhenAvailable: Bool = true,
        lowBatteryThreshold: Int = 20
    ) {
        self.targetDeviceFilter = targetDeviceFilter
        self.liveActivityEnabled = liveActivityEnabled
        self.backgroundScanningEnabled = backgroundScanningEnabled
        self.showCaseWhenAvailable = showCaseWhenAvailable
        self.lowBatteryThreshold = lowBatteryThreshold
    }
}
