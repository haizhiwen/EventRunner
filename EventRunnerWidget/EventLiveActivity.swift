import ActivityKit
import SwiftUI
import WidgetKit

/// 实时活动。
///
/// 零服务器下的实现要点：
/// - 倒计时用 Text(timerInterval:) 由系统渲染，App 不用每秒更新；
/// - 不做多阶段自动切换（锁屏时不可靠），只展示当前这一段的结束时间；
/// - 提供「完成」按钮，交互直接走 AppIntent，不打开 App。
struct EventLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: EventActivityAttributes.self) { context in
            LiveActivityLockScreenView(context: context)
                .activityBackgroundTint(Color.black.opacity(0.72))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.state.symbol)
                        .font(.title2)
                        .foregroundStyle(context.state.accent.color)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    timerText(context)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.title)
                        .font(.headline)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text("widget.remaining")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        timerText(context)
                        Spacer()
                        Button(intent: CompleteEventIntent(eventID: context.attributes.eventID)) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(context.state.accent.color)
                    }
                }
            } compactLeading: {
                Image(systemName: context.state.symbol)
                    .foregroundStyle(context.state.accent.color)
            } compactTrailing: {
                timerText(context)
                    .frame(width: 44)
            } minimal: {
                Image(systemName: context.state.symbol)
                    .foregroundStyle(context.state.accent.color)
            }
            .widgetURL(URL(string: "eventrunner://event/\(context.attributes.eventID.uuidString)"))
            .keylineTint(context.state.accent.color)
        }
    }

    @ViewBuilder
    private func timerText(
        _ context: ActivityViewContext<EventActivityAttributes>
    ) -> some View {
        Text(
            timerInterval: context.attributes.startDate...context.state.endDate,
            countsDown: context.state.isCountDown
        )
        .font(.system(.title3, design: .rounded).weight(.semibold))
        .monospacedDigit()
        .multilineTextAlignment(.center)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }
}

struct LiveActivityLockScreenView: View {
    let context: ActivityViewContext<EventActivityAttributes>

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: context.state.symbol)
                    .foregroundStyle(context.state.accent.color)
                Text(context.state.title)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                if context.state.counter > 0 {
                    Text("x\(context.state.counter)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            HStack(alignment: .lastTextBaseline) {
                Text(
                    timerInterval: context.attributes.startDate...context.state.endDate,
                    countsDown: context.state.isCountDown
                )
                .font(.system(.title, design: .rounded).weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)

                Spacer()

                Button(intent: CompleteEventIntent(eventID: context.attributes.eventID)) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 28))
                }
                .buttonStyle(.plain)
                .foregroundStyle(context.state.accent.color)
            }
        }
        .padding()
    }
}
