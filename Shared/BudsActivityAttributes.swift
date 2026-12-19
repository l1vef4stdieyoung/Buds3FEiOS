import ActivityKit
import Foundation

public struct BudsActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        public var isConnected: Bool
        public var leftPercent: Int?
        public var rightPercent: Int?
        public var casePercent: Int?
        public var combinedPercent: Int?
        public var isLeftCharging: Bool
        public var isRightCharging: Bool
        public var isCaseCharging: Bool
        public var sourceLabel: String
        public var lastUpdated: Date

        public init(
            isConnected: Bool,
            leftPercent: Int? = nil,
            rightPercent: Int? = nil,
            casePercent: Int? = nil,
            combinedPercent: Int? = nil,
            isLeftCharging: Bool = false,
            isRightCharging: Bool = false,
            isCaseCharging: Bool = false,
            sourceLabel: String,
            lastUpdated: Date = Date()
        ) {
            self.isConnected = isConnected
            self.leftPercent = leftPercent
            self.rightPercent = rightPercent
            self.casePercent = casePercent
            self.combinedPercent = combinedPercent
            self.isLeftCharging = isLeftCharging
            self.isRightCharging = isRightCharging
            self.isCaseCharging = isCaseCharging
            self.sourceLabel = sourceLabel
            self.lastUpdated = lastUpdated
        }

        public init(from state: BudsBatteryState) {
            self.init(
                isConnected: state.isConnected,
                leftPercent: state.leftPercent,
                rightPercent: state.rightPercent,
                casePercent: state.casePercent,
                combinedPercent: state.combinedPercent,
                isLeftCharging: state.isLeftCharging,
                isRightCharging: state.isRightCharging,
                isCaseCharging: state.isCaseCharging,
                sourceLabel: state.source.shortLabel,
                lastUpdated: state.lastUpdated ?? Date()
            )
        }

        public var primaryPercent: Int? {
            let buds = [leftPercent, rightPercent].compactMap { $0 }
            if !buds.isEmpty { return buds.min() }
            return combinedPercent ?? casePercent
        }
    }

    public var deviceName: String

    public init(deviceName: String) {
        self.deviceName = deviceName
    }
}
