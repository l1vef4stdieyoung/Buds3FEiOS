import AVFoundation
import Foundation
import Observation

public struct ConnectedAudioOutput: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let portType: String
    public let isTargetBuds: Bool
}

@MainActor
@Observable
public final class BluetoothAudioMonitor {
    public private(set) var isTargetConnected: Bool = false
    public private(set) var connectedDeviceName: String?
    public private(set) var bluetoothOutputs: [ConnectedAudioOutput] = []

    public var onRouteChanged: ((Bool, String?) -> Void)?

    private var targetFilter: String = BudsAppGroupConfig.defaultTargetName
    @ObservationIgnored
    private var routeObserver: NSObjectProtocol?

    public init() {}

    isolated deinit {
        if let routeObserver {
            NotificationCenter.default.removeObserver(routeObserver)
        }
    }

    public func start(targetFilter: String) {
        self.targetFilter = targetFilter
        configureAudioSession()

        if routeObserver == nil {
            routeObserver = NotificationCenter.default.addObserver(
                forName: AVAudioSession.routeChangeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.evaluateCurrentRoute()
                }
            }
        }

        evaluateCurrentRoute()
    }

    public func updateTargetFilter(_ filter: String) {
        targetFilter = filter
        evaluateCurrentRoute()
    }

    public func refresh() {
        evaluateCurrentRoute()
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        // Ambient + mixWithOthers so observing audio routes never interrupts music or calls.
        try? session.setCategory(.ambient, options: [.mixWithOthers])
    }

    private func evaluateCurrentRoute() {
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
        let bluetoothPortTypes: Set<AVAudioSession.Port> = [
            .bluetoothA2DP,
            .bluetoothHFP,
            .bluetoothLE
        ]

        let mapped: [ConnectedAudioOutput] = outputs
            .filter { bluetoothPortTypes.contains($0.portType) }
            .map { port in
                ConnectedAudioOutput(
                    id: port.uid,
                    name: port.portName,
                    portType: Self.readablePortType(port.portType),
                    isTargetBuds: Self.matchesTarget(port.portName, filter: targetFilter)
                )
            }

        let matched = mapped.first(where: { $0.isTargetBuds })
        let wasConnected = isTargetConnected
        let previousName = connectedDeviceName

        bluetoothOutputs = mapped
        isTargetConnected = matched != nil
        connectedDeviceName = matched?.name

        if wasConnected != isTargetConnected || previousName != connectedDeviceName {
            onRouteChanged?(isTargetConnected, connectedDeviceName)
        }
    }

    public static func matchesTarget(_ name: String, filter: String) -> Bool {
        let normalizedName = name.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedName.isEmpty else { return false }

        let normalizedFilter = filter.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if !normalizedFilter.isEmpty {
            if normalizedName.contains(normalizedFilter) {
                return true
            }
            // Also tolerate "Buds 3 FE" vs "Buds3 FE" spacing differences.
            let compactName = normalizedName.replacingOccurrences(of: " ", with: "")
            let compactFilter = normalizedFilter.replacingOccurrences(of: " ", with: "")
            if compactName.contains(compactFilter) {
                return true
            }
        }

        return BudsAppGroupConfig.defaultMatchKeywords.contains { keyword in
            normalizedName.contains(keyword)
        }
    }

    private static func readablePortType(_ portType: AVAudioSession.Port) -> String {
        switch portType {
        case .bluetoothA2DP: return "A2DP Stereo"
        case .bluetoothHFP: return "Hands-Free"
        case .bluetoothLE: return "Bluetooth LE"
        default: return "Bluetooth"
        }
    }
}
