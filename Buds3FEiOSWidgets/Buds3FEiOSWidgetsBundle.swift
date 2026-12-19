import SwiftUI
import WidgetKit

@main
struct Buds3FEiOSWidgetsBundle: WidgetBundle {
    var body: some Widget {
        BudsBatterySmallWidget()
        BudsBatteryMediumWidget()
        BudsBatteryCircularWidget()
        BudsBatteryRectangularWidget()
        BudsBatteryInlineWidget()
        BudsLiveActivityWidget()
    }
}
