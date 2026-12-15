import WidgetKit
import SwiftUI

@main
struct RunCheckWidgetsBundle: WidgetBundle {
    var body: some Widget {
        RunCheckProgressWidget()
        StepsTodayControl()
        OpenRunCheckControl()
    }
}
