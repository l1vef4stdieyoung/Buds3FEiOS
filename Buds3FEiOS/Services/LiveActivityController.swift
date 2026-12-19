@preconcurrency import ActivityKit
import Foundation

@MainActor
public final class LiveActivityController {
    private var currentActivity: Activity<BudsActivityAttributes>? {
        Activity<BudsActivityAttributes>.activities.first
    }

    public init() {}

    public func sync(state: BudsBatteryState, enabled: Bool) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        guard enabled && state.isConnected else {
            endAll()
            return
        }

        let contentState = BudsActivityAttributes.ContentState(from: state)
        let content = ActivityContent(
            state: contentState,
            staleDate: Calendar.current.date(byAdding: .minute, value: 15, to: Date())
        )

        if let activity = currentActivity {
            Task {
                await activity.update(content)
            }
        } else {
            let attributes = BudsActivityAttributes(deviceName: state.deviceName)
            do {
                _ = try Activity.request(
                    attributes: attributes,
                    content: content,
                    pushType: nil
                )
            } catch {
                // Live Activity creation can fail if user disabled it in iOS Settings.
            }
        }
    }

    public func endAll() {
        let activities = Activity<BudsActivityAttributes>.activities
        guard !activities.isEmpty else { return }
        Task {
            for activity in activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
