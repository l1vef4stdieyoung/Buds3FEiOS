@preconcurrency import CoreBluetooth
import Foundation
import Observation

public struct BLETelemetryUpdate: Sendable {
    public var deviceName: String?
    public var isBLEReachable: Bool
    public var isCaseLidOpen: Bool?
    public var leftPercent: Int?
    public var rightPercent: Int?
    public var casePercent: Int?
    public var combinedPercent: Int?
    public var isLeftCharging: Bool?
    public var isRightCharging: Bool?
    public var isCaseCharging: Bool?
    public var rssi: Int?
    public var source: BatteryDataSource
}

public struct DiscoveredBLEEntry: Identifiable, Equatable, Sendable {
    public let id: UUID
    public var name: String
    public var rssi: Int
    public var lastSeen: Date
    public var manufacturerCompanyID: String?
    public var manufacturerHex: String?
    public var serviceUUIDs: [String]
    public var fastPairHex: String?
    public var gattBatterySummary: String?
    public var isLikelySamsungBuds: Bool
}

@MainActor
@Observable
public final class BudsBLEManager: NSObject {
    public static let batteryServiceUUID = CBUUID(string: "180F")
    public static let batteryLevelCharUUID = CBUUID(string: "2A19")
    public static let batteryLevelStatusCharUUID = CBUUID(string: "2A1B")
    public static let deviceInfoServiceUUID = CBUUID(string: "180A")
    public static let fastPairServiceUUID = CBUUID(string: "FE2C")
    public static let userDescriptionUUID = CBUUID(string: "2901")
    public static let presentationFormatUUID = CBUUID(string: "2904")
    public static let samsungCompanyID: UInt16 = 0x0075

    public private(set) var bluetoothState: CBManagerState = .unknown
    public private(set) var isScanning: Bool = false
    public private(set) var connectedPeripheralName: String?
    public private(set) var discoveredDevices: [DiscoveredBLEEntry] = []
    public private(set) var diagnosticLog: [String] = []
    public private(set) var lastSamsungPayloadLength: Int?

    public var onTelemetryUpdate: ((BLETelemetryUpdate) -> Void)?
    public var onPeripheralDisconnected: (() -> Void)?

    @ObservationIgnored
    private var centralManager: CBCentralManager?
    @ObservationIgnored
    private var activePeripheral: CBPeripheral?
    @ObservationIgnored
    private var batteryCharacteristicSlots: [ObjectIdentifier: BatterySlot] = [:]
    @ObservationIgnored
    private var characteristicDescriptorsPending: Set<ObjectIdentifier> = []
    @ObservationIgnored
    private var lastSamsungLengths: [UUID: Int] = [:]
    @ObservationIgnored
    private var isInBackground: Bool = false
    @ObservationIgnored
    private var backgroundScanningEnabled: Bool = true
    @ObservationIgnored
    private var targetFilter: String = BudsAppGroupConfig.defaultTargetName

    private enum BatterySlot: Sendable {
        case unknown(index: Int)
        case left
        case right
        case chargingCase
        case combined
    }

    private let maxLogLines = 80
    private let maxDiscoveredEntries = 30

    public override init() {
        super.init()
    }

    public func start(targetFilter: String, backgroundEnabled: Bool) {
        self.targetFilter = targetFilter
        self.backgroundScanningEnabled = backgroundEnabled

        guard centralManager == nil else {
            beginScanningIfReady()
            return
        }

        var options: [String: Any] = [CBCentralManagerOptionShowPowerAlertKey: false]
        if backgroundEnabled {
            options[CBCentralManagerOptionRestoreIdentifierKey] = "com.buds3feios.central"
        }
        centralManager = CBCentralManager(delegate: self, queue: .main, options: options)
        appendLog("Initialized CoreBluetooth central manager")
    }

    public func updateSettings(targetFilter: String, backgroundEnabled: Bool) {
        self.targetFilter = targetFilter
        self.backgroundScanningEnabled = backgroundEnabled
    }

    public func setBackgroundMode(_ inBackground: Bool) {
        guard isInBackground != inBackground else { return }
        isInBackground = inBackground
        if inBackground && !backgroundScanningEnabled {
            stopScanning()
        } else {
            beginScanningIfReady()
        }
    }

    public func restartScan() {
        stopScanning()
        discoveredDevices.removeAll()
        beginScanningIfReady()
        pollConnectedBatteryPeripherals()
    }

    public func pollConnectedBatteryPeripherals() {
        guard let central = centralManager, central.state == .poweredOn else { return }

        // Query already-connected peripherals exposing standard GATT Battery Service (0x180F)
        let connected = central.retrieveConnectedPeripherals(withServices: [Self.batteryServiceUUID])
        if !connected.isEmpty {
            appendLog("Found \(connected.count) connected GATT Battery peripheral(s)")
        }
        for peripheral in connected {
            let name = peripheral.name ?? ""
            if BluetoothAudioMonitor.matchesTarget(name, filter: targetFilter) || activePeripheral == nil {
                connectIfNeeded(peripheral, reason: "retrieved connected 0x180F")
            }
        }

        // Also re-read cached characteristics if already connected
        if let activePeripheral, activePeripheral.state == .connected {
            for service in activePeripheral.services ?? [] where service.uuid == Self.batteryServiceUUID {
                for characteristic in service.characteristics ?? [] where characteristic.uuid == Self.batteryLevelCharUUID {
                    activePeripheral.readValue(for: characteristic)
                }
            }
        }
    }

    public func clearDiagnostics() {
        diagnosticLog.removeAll()
        discoveredDevices.removeAll()
    }

    public var bluetoothStateDescription: String {
        switch bluetoothState {
        case .poweredOn: return "Powered On"
        case .poweredOff: return "Powered Off"
        case .unauthorized: return "Permission Denied"
        case .unsupported: return "Unsupported"
        case .resetting: return "Resetting"
        case .unknown: return "Initializing"
        @unknown default: return "Unknown"
        }
    }

    private func beginScanningIfReady() {
        guard let central = centralManager, central.state == .poweredOn else { return }
        if isInBackground && !backgroundScanningEnabled { return }

        let services: [CBUUID]? = isInBackground
            ? [Self.batteryServiceUUID, Self.fastPairServiceUUID]
            : nil

        central.scanForPeripherals(
            withServices: services,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
        )
        isScanning = true
        appendLog(isInBackground ? "Scanning (background: 180F, FE2C)" : "Scanning (foreground: all BLE ads)")
        pollConnectedBatteryPeripherals()
    }

    private func stopScanning() {
        centralManager?.stopScan()
        isScanning = false
    }

    private func connectIfNeeded(_ peripheral: CBPeripheral, reason: String) {
        if activePeripheral?.identifier == peripheral.identifier && peripheral.state != .disconnected {
            return
        }
        activePeripheral = peripheral
        peripheral.delegate = self
        centralManager?.connect(peripheral, options: nil)
        appendLog("Connecting to \(peripheral.name ?? peripheral.identifier.uuidString.prefix(8).description) (\(reason))")
    }

    private func appendLog(_ message: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        let line = "[\(formatter.string(from: Date()))] \(message)"
        diagnosticLog.insert(line, at: 0)
        if diagnosticLog.count > maxLogLines {
            diagnosticLog.removeLast(diagnosticLog.count - maxLogLines)
        }
    }

    private func handleDiscovery(
        peripheral: CBPeripheral,
        peripheralID: UUID,
        name: String,
        serviceUUIDs: [String],
        fastPairData: Data?,
        manufacturerData: Data?,
        isConnectable: Bool,
        rssi: Int
    ) {
        var companyID: UInt16?
        var manufacturerHex: String?
        var isSamsung = false
        if let manufacturerData, manufacturerData.count >= 2 {
            let id = UInt16(manufacturerData[0]) | (UInt16(manufacturerData[1]) << 8)
            companyID = id
            manufacturerHex = manufacturerData.hexString
            isSamsung = (id == Self.samsungCompanyID)
        }

        let nameMatchesTarget = BluetoothAudioMonitor.matchesTarget(name, filter: targetFilter)
        let exposesBatteryService = serviceUUIDs.contains(Self.batteryServiceUUID.uuidString)
        let isLikelyTarget = nameMatchesTarget || (isSamsung && !name.hasPrefix("Unknown")) || (fastPairData != nil && nameMatchesTarget)

        // Update diagnostics list for Samsung / Fast Pair / Battery / matching devices
        if isSamsung || fastPairData != nil || exposesBatteryService || nameMatchesTarget {
            recordDiscoveredDevice(
                id: peripheralID,
                name: name,
                rssi: rssi,
                companyID: companyID.map { String(format: "0x%04X", $0) },
                manufacturerHex: manufacturerHex,
                serviceUUIDs: serviceUUIDs,
                fastPairHex: fastPairData?.hexString,
                isLikelySamsungBuds: isLikelyTarget
            )
        }

        // Handle Samsung Manufacturer Data (0x0075) — lid-open length jump heuristic
        // Note: Buds 3 series encrypts passive BLE battery bytes in 0x0075; we never fabricate percentages.
        if isSamsung, let manufacturerData, nameMatchesTarget || lastSamsungLengths[peripheralID] != nil {
            let previousLen = lastSamsungLengths[peripheralID]
            lastSamsungLengths[peripheralID] = manufacturerData.count
            lastSamsungPayloadLength = manufacturerData.count

            var lidOpen: Bool?
            if let previousLen {
                if manufacturerData.count - previousLen >= 10 {
                    lidOpen = true
                    appendLog("Samsung 0x0075 length jump (\(previousLen) → \(manufacturerData.count)): case lid opened")
                } else if previousLen - manufacturerData.count >= 10 {
                    lidOpen = false
                }
            }

            if nameMatchesTarget {
                onTelemetryUpdate?(
                    BLETelemetryUpdate(
                        deviceName: name,
                        isBLEReachable: true,
                        isCaseLidOpen: lidOpen,
                        rssi: rssi == 127 ? nil : rssi,
                        source: .bleSamsungPacket
                    )
                )
            }
        }

        // Handle Google Fast Pair (0xFE2C) unencrypted battery broadcast if present
        if let fastPairData, let parsed = Self.parseFastPairBattery(fastPairData), nameMatchesTarget {
            appendLog("Parsed Fast Pair battery frame: L=\(parsed.left.map(String.init) ?? "-") R=\(parsed.right.map(String.init) ?? "-") C=\(parsed.caseBattery.map(String.init) ?? "-")")
            onTelemetryUpdate?(
                BLETelemetryUpdate(
                    deviceName: name,
                    isBLEReachable: true,
                    leftPercent: parsed.left,
                    rightPercent: parsed.right,
                    casePercent: parsed.caseBattery,
                    isLeftCharging: parsed.leftCharging,
                    isRightCharging: parsed.rightCharging,
                    isCaseCharging: parsed.caseCharging,
                    rssi: rssi == 127 ? nil : rssi,
                    source: .bleFastPair
                )
            )
        }

        // Connect to matching peripherals exposing GATT Battery Service (0x180F)
        if nameMatchesTarget && exposesBatteryService {
            connectIfNeeded(peripheral, reason: "matches target + advertises 0x180F")
        } else if nameMatchesTarget && isConnectable && activePeripheral == nil {
            connectIfNeeded(peripheral, reason: "matches target")
        }
    }

    private func recordDiscoveredDevice(
        id: UUID,
        name: String,
        rssi: Int,
        companyID: String?,
        manufacturerHex: String?,
        serviceUUIDs: [String],
        fastPairHex: String?,
        isLikelySamsungBuds: Bool
    ) {
        if let index = discoveredDevices.firstIndex(where: { $0.id == id }) {
            discoveredDevices[index].name = name == "Unknown BLE Device" ? discoveredDevices[index].name : name
            discoveredDevices[index].rssi = rssi
            discoveredDevices[index].lastSeen = Date()
            if let companyID { discoveredDevices[index].manufacturerCompanyID = companyID }
            if let manufacturerHex { discoveredDevices[index].manufacturerHex = manufacturerHex }
            if !serviceUUIDs.isEmpty { discoveredDevices[index].serviceUUIDs = serviceUUIDs }
            if let fastPairHex { discoveredDevices[index].fastPairHex = fastPairHex }
            discoveredDevices[index].isLikelySamsungBuds = discoveredDevices[index].isLikelySamsungBuds || isLikelySamsungBuds
        } else {
            discoveredDevices.insert(
                DiscoveredBLEEntry(
                    id: id,
                    name: name,
                    rssi: rssi,
                    lastSeen: Date(),
                    manufacturerCompanyID: companyID,
                    manufacturerHex: manufacturerHex,
                    serviceUUIDs: serviceUUIDs,
                    fastPairHex: fastPairHex,
                    gattBatterySummary: nil,
                    isLikelySamsungBuds: isLikelySamsungBuds
                ),
                at: 0
            )
            if discoveredDevices.count > maxDiscoveredEntries {
                discoveredDevices.removeLast(discoveredDevices.count - maxDiscoveredEntries)
            }
        }
        discoveredDevices.sort { lhs, rhs in
            if lhs.isLikelySamsungBuds != rhs.isLikelySamsungBuds {
                return lhs.isLikelySamsungBuds && !rhs.isLikelySamsungBuds
            }
            return lhs.rssi > rhs.rssi
        }
    }

    /// Parses optional Google Fast Pair (0xFE2C) unencrypted battery LTV field (type 0x33 / 0x34).
    /// Returns nil when data is encrypted, malformed, or does not contain valid 0...100 percentages.
    private static func parseFastPairBattery(
        _ data: Data
    ) -> (left: Int?, right: Int?, caseBattery: Int?, leftCharging: Bool, rightCharging: Bool, caseCharging: Bool)? {
        let bytes = [UInt8](data)
        guard bytes.count >= 4 else { return nil }

        // Skip standard 3-byte model ID only when header indicates unencrypted battery LTV follows
        var index = 0
        while index < bytes.count {
            let header = bytes[index]
            let length = Int((header >> 4) & 0x0F)
            let type = header & 0x0F

            // Fast Pair battery data type: 0b0011 (0x3) with length 3 bytes (L, R, Case),
            // or 0b0100 (0x4) with length 3 bytes (suppress notification).
            if (type == 0x03 || type == 0x04), length == 3, index + 3 < bytes.count {
                let rawL = bytes[index + 1]
                let rawR = bytes[index + 2]
                let rawC = bytes[index + 3]

                let lCharging = (rawL & 0x80) != 0
                let rCharging = (rawR & 0x80) != 0
                let cCharging = (rawC & 0x80) != 0

                let lVal = Int(rawL & 0x7F)
                let rVal = Int(rawR & 0x7F)
                let cVal = Int(rawC & 0x7F)

                let left: Int? = (0...100).contains(lVal) ? lVal : nil
                let right: Int? = (0...100).contains(rVal) ? rVal : nil
                let caseBat: Int? = (0...100).contains(cVal) ? cVal : nil

                if left != nil || right != nil || caseBat != nil {
                    return (left, right, caseBat, lCharging, rCharging, cCharging)
                }
            }

            if length == 0 {
                index += 1
            } else {
                index += 1 + length
            }
        }

        return nil
    }

    private func handleBatteryLevelRead(peripheral: CBPeripheral, characteristic: CBCharacteristic, value: Data) {
        guard let rawByte = value.first, rawByte <= 100 else { return }
        let percent = Int(rawByte)
        let key = ObjectIdentifier(characteristic)
        let slot = batteryCharacteristicSlots[key] ?? .combined

        var update = BLETelemetryUpdate(
            deviceName: peripheral.name,
            isBLEReachable: true,
            source: .gattBatteryService
        )

        switch slot {
        case .left:
            update.leftPercent = percent
            appendLog("GATT Left battery: \(percent)%")
        case .right:
            update.rightPercent = percent
            appendLog("GATT Right battery: \(percent)%")
        case .chargingCase:
            update.casePercent = percent
            appendLog("GATT Case battery: \(percent)%")
        case .combined:
            update.combinedPercent = percent
            appendLog("GATT Battery: \(percent)%")
        case .unknown(let index):
            if index == 0 {
                update.combinedPercent = percent
            } else if index == 1 {
                update.rightPercent = percent
            } else if index == 2 {
                update.casePercent = percent
            }
            appendLog("GATT Battery[\(index)]: \(percent)%")
        }

        if let idx = discoveredDevices.firstIndex(where: { $0.id == peripheral.identifier }) {
            discoveredDevices[idx].gattBatterySummary = "\(percent)%"
        }

        onTelemetryUpdate?(update)
    }

    private func handleBatteryStatusRead(peripheral: CBPeripheral, value: Data) {
        // GATT Battery Level Status (0x2A1B): bytes[0] = Flags, bytes[1] = Power State bitfield
        let bytes = [UInt8](value)
        guard bytes.count >= 2 else { return }
        let powerState = bytes[1]
        let isCharging = ((powerState >> 1) & 0x03) == 0x01
        appendLog("GATT Battery Status charging=\(isCharging)")
        onTelemetryUpdate?(
            BLETelemetryUpdate(
                deviceName: peripheral.name,
                isBLEReachable: true,
                isLeftCharging: isCharging,
                isRightCharging: isCharging,
                source: .gattBatteryService
            )
        )
    }

    private func applyDescriptorLabel(_ label: String, to characteristic: CBCharacteristic) {
        let lower = label.lowercased()
        let key = ObjectIdentifier(characteristic)
        if lower.contains("left") {
            batteryCharacteristicSlots[key] = .left
        } else if lower.contains("right") {
            batteryCharacteristicSlots[key] = .right
        } else if lower.contains("case") || lower.contains("cradle") {
            batteryCharacteristicSlots[key] = .chargingCase
        } else {
            batteryCharacteristicSlots[key] = .combined
        }
        appendLog("Battery descriptor mapped: \"\(label)\"")
    }
}

extension BudsBLEManager: CBCentralManagerDelegate {
    nonisolated public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        MainActor.assumeIsolated {
            self.bluetoothState = central.state
            self.appendLog("Bluetooth state: \(self.bluetoothStateDescription)")
            if central.state == .poweredOn {
                self.beginScanningIfReady()
            } else {
                self.isScanning = false
            }
        }
    }

    nonisolated public func centralManager(
        _ central: CBCentralManager,
        willRestoreState dict: [String: Any]
    ) {
        let peripheralID = (dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral])?.first?.identifier
        MainActor.assumeIsolated {
            if let peripheralID,
               let first = central.retrievePeripherals(withIdentifiers: [peripheralID]).first {
                self.activePeripheral = first
                first.delegate = self
                self.connectedPeripheralName = first.name
                self.appendLog("Restored BLE peripheral: \(first.name ?? "Unnamed")")
            }
        }
    }

    nonisolated public func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let name = (advertisementData[CBAdvertisementDataLocalNameKey] as? String)
            ?? peripheral.name
            ?? "Unknown BLE Device"
        let serviceUUIDs = ((advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID]) ?? [])
            .map(\.uuidString)
        let serviceData = (advertisementData[CBAdvertisementDataServiceDataKey] as? [CBUUID: Data]) ?? [:]
        let fastPairData = serviceData.first { $0.key.uuidString == "FE2C" }?.value
        let manufacturerData = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data
        let isConnectable = advertisementData[CBAdvertisementDataIsConnectable] as? Bool ?? false
        let peripheralID = peripheral.identifier

        MainActor.assumeIsolated {
            self.handleDiscovery(
                peripheral: peripheral,
                peripheralID: peripheralID,
                name: name,
                serviceUUIDs: serviceUUIDs,
                fastPairData: fastPairData,
                manufacturerData: manufacturerData,
                isConnectable: isConnectable,
                rssi: RSSI.intValue
            )
        }
    }

    nonisolated public func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        MainActor.assumeIsolated {
            self.connectedPeripheralName = peripheral.name
            self.batteryCharacteristicSlots.removeAll()
            self.characteristicDescriptorsPending.removeAll()
            self.appendLog("Connected to \(peripheral.name ?? "BLE Peripheral")")
            peripheral.discoverServices([Self.batteryServiceUUID, Self.deviceInfoServiceUUID])
            peripheral.readRSSI()
        }
    }

    nonisolated public func centralManager(
        _ central: CBCentralManager,
        didDisconnectPeripheral peripheral: CBPeripheral,
        error: Error?
    ) {
        MainActor.assumeIsolated {
            if self.activePeripheral?.identifier == peripheral.identifier {
                self.activePeripheral = nil
                self.connectedPeripheralName = nil
            }
            self.appendLog("Disconnected BLE peripheral\(error.map { ": \($0.localizedDescription)" } ?? "")")
            self.onPeripheralDisconnected?()
        }
    }

    nonisolated public func centralManager(
        _ central: CBCentralManager,
        didFailToConnect peripheral: CBPeripheral,
        error: Error?
    ) {
        MainActor.assumeIsolated {
            if self.activePeripheral?.identifier == peripheral.identifier {
                self.activePeripheral = nil
            }
            self.appendLog("Failed to connect: \(error?.localizedDescription ?? "unknown error")")
        }
    }
}

extension BudsBLEManager: CBPeripheralDelegate {
    nonisolated public func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        MainActor.assumeIsolated {
            if let error {
                self.appendLog("Service discovery error: \(error.localizedDescription)")
                return
            }
            let services = peripheral.services ?? []
            let ids = services.map { $0.uuid.uuidString }.joined(separator: ", ")
            self.appendLog("Discovered services: [\(ids)]")
            for service in services where service.uuid == Self.batteryServiceUUID {
                peripheral.discoverCharacteristics(
                    [Self.batteryLevelCharUUID, Self.batteryLevelStatusCharUUID],
                    for: service
                )
            }
        }
    }

    nonisolated public func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverCharacteristicsFor service: CBService,
        error: Error?
    ) {
        MainActor.assumeIsolated {
            let characteristics = service.characteristics ?? []
            var index = self.batteryCharacteristicSlots.count
            for char in characteristics {
                if char.uuid == Self.batteryLevelCharUUID {
                    let key = ObjectIdentifier(char)
                    self.batteryCharacteristicSlots[key] = .unknown(index: index)
                    index += 1
                    peripheral.discoverDescriptors(for: char)
                    self.characteristicDescriptorsPending.insert(key)
                    if char.properties.contains(.notify) {
                        peripheral.setNotifyValue(true, for: char)
                    }
                    peripheral.readValue(for: char)
                } else if char.uuid == Self.batteryLevelStatusCharUUID {
                    if char.properties.contains(.notify) {
                        peripheral.setNotifyValue(true, for: char)
                    }
                    peripheral.readValue(for: char)
                }
            }
        }
    }

    nonisolated public func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverDescriptorsFor characteristic: CBCharacteristic,
        error: Error?
    ) {
        MainActor.assumeIsolated {
            for descriptor in characteristic.descriptors ?? [] where descriptor.uuid == Self.userDescriptionUUID {
                peripheral.readValue(for: descriptor)
            }
            self.characteristicDescriptorsPending.remove(ObjectIdentifier(characteristic))
        }
    }

    nonisolated public func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateValueFor descriptor: CBDescriptor,
        error: Error?
    ) {
        MainActor.assumeIsolated {
            guard let label = descriptor.value as? String,
                  let characteristic = descriptor.characteristic else { return }
            self.applyDescriptorLabel(label, to: characteristic)
            peripheral.readValue(for: characteristic)
        }
    }

    nonisolated public func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateValueFor characteristic: CBCharacteristic,
        error: Error?
    ) {
        MainActor.assumeIsolated {
            guard let value = characteristic.value else { return }
            if characteristic.uuid == Self.batteryLevelCharUUID {
                self.handleBatteryLevelRead(peripheral: peripheral, characteristic: characteristic, value: value)
            } else if characteristic.uuid == Self.batteryLevelStatusCharUUID {
                self.handleBatteryStatusRead(peripheral: peripheral, value: value)
            }
        }
    }

    nonisolated public func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        MainActor.assumeIsolated {
            let rssiValue = RSSI.intValue
            guard error == nil, rssiValue != 127 else { return }
            self.onTelemetryUpdate?(
                BLETelemetryUpdate(
                    deviceName: peripheral.name,
                    isBLEReachable: true,
                    rssi: rssiValue,
                    source: .gattBatteryService
                )
            )
        }
    }
}

private extension Data {
    var hexString: String {
        map { String(format: "%02X", $0) }.joined(separator: " ")
    }
}
