import WidgetKit

struct BudsBatteryEntry: TimelineEntry {
    let date: Date
    let state: BudsBatteryState
}

struct BudsBatteryTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> BudsBatteryEntry {
        BudsBatteryEntry(date: Date(), state: .previewConnected)
    }

    func getSnapshot(in context: Context, completion: @escaping (BudsBatteryEntry) -> Void) {
        let state = context.isPreview ? .previewConnected : SharedStore.shared.loadState()
        completion(BudsBatteryEntry(date: Date(), state: state))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BudsBatteryEntry>) -> Void) {
        let state = SharedStore.shared.loadState()
        let entry = BudsBatteryEntry(date: Date(), state: state)
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}
