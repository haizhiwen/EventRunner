import SwiftUI
import WidgetKit

@main
struct EventRunnerWidgetBundle: WidgetBundle {
    var body: some Widget {
        CountdownWidget()
        EventLiveActivityWidget()
        QuickActionControl()
    }
}
