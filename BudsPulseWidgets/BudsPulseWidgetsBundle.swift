import SwiftUI
import WidgetKit

@main
struct BudsPulseWidgetsBundle: WidgetBundle {
    var body: some Widget {
        BudsBatterySmallWidget()
        BudsBatteryMediumWidget()
        BudsBatteryCircularWidget()
        BudsBatteryRectangularWidget()
        BudsBatteryInlineWidget()
        BudsLiveActivityWidget()
    }
}
