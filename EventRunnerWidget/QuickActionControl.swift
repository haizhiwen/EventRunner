import AppIntents
import SwiftUI
import WidgetKit

/// 控制中心控件：一键完成当前最紧急的活动事件。
///
/// 注意 ControlWidget 不支持 per-instance 配置，所以这里做的是
/// "作用于当前最紧急事件" 的语义，而不是每个事件一个控件。
struct QuickActionControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.opcyj.eventrunner.complete") {
            ControlWidgetButton(action: CompleteNextEventIntent()) {
                Label("widget.done", systemImage: "checkmark.circle.fill")
            }
        }
    }
}
