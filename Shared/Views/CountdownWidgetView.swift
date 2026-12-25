import SwiftUI
import WidgetKit

extension SnapshotEvent {
    static let placeholder = SnapshotEvent(
        id: UUID(),
        title: L10n.string("template.medication.title"),
        symbol: "pills",
        accent: .teal,
        kind: .intervalTimer,
        startDate: Date(),
        endDate: Date().addingTimeInterval(3_600),
        counter: 0,
        isCountDown: true
    )
}

struct CountdownEntry: TimelineEntry {
    let date: Date
    let event: SnapshotEvent?
    let isPlaceholder: Bool
}

/// 小组件的界面实现。
///
/// 放在 Shared 里，让 App target 与 Widget Extension 共用同一份视图代码：
/// - 小组件和 App 里看到的样式永远一致，不会出现两套实现漂移；
/// - 商店截图可以直接用真实的小组件视图渲染，不存在"示意图与实物不符"。
struct CountdownWidgetView: View {
    @Environment(\.widgetFamily) private var environmentFamily

    /// 小组件家族。nil 表示交给运行环境决定（真实小组件场景）；
    /// 指定具体值用于 App 内预览与导出。
    let family: WidgetFamily?
    let entry: CountdownEntry

    var body: some View {
        Group {
            if let event = entry.event {
                switch resolvedFamily {
                case .systemMedium:
                    medium(event)
                case .systemLarge:
                    large(event)
                case .accessoryCircular:
                    accessoryCircular(event)
                case .accessoryRectangular:
                    accessoryRectangular(event)
                case .accessoryInline:
                    accessoryInline(event)
                default:
                    small(event)
                }
            } else {
                empty
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [
                    entry.event?.accent.color.opacity(0.28) ?? Color.gray.opacity(0.18),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var resolvedFamily: WidgetFamily {
        family ?? environmentFamily
    }

    // MARK: - 尺寸

    private func small(_ event: SnapshotEvent) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: event.symbol)
                    .foregroundStyle(event.accent.color)
                Spacer()
                if event.counter > 0 {
                    Text("x\(event.counter)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
            Text(event.title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            CountdownText(
                start: event.startDate,
                end: event.endDate,
                countsDown: event.isCountDown,
                font: .system(.title2, design: .rounded).weight(.bold)
            )
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            Spacer(minLength: 0)
            actionButtons(event, compact: true)
        }
    }

    private func medium(_ event: SnapshotEvent) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Image(systemName: event.symbol)
                    .font(.title3)
                    .foregroundStyle(event.accent.color)
                Text(event.title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                CountdownText(
                    start: event.startDate,
                    end: event.endDate,
                    countsDown: event.isCountDown,
                    font: .system(.title, design: .rounded).weight(.bold)
                )
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                Spacer(minLength: 0)
            }
            Spacer(minLength: 0)
            actionButtons(event, compact: false)
        }
    }

    private func large(_ event: SnapshotEvent) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: event.symbol)
                    .font(.title2)
                    .foregroundStyle(event.accent.color)
                Text(event.title).font(.headline).lineLimit(1)
                Spacer()
                if event.counter > 0 {
                    Text(L10n.string("widget.completedTimes", event.counter))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            CountdownText(
                start: event.startDate,
                end: event.endDate,
                countsDown: event.isCountDown,
                font: .system(size: 44, weight: .bold, design: .rounded),
                dayUnitSize: 0.35
            )
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            Text(event.endDate.formatted(.dateTime.month().day().weekday().hour().minute()))
                .font(.caption)
                .foregroundStyle(.secondary)
            ProgressView(value: progress(for: event))
                .tint(event.accent.color)
            Spacer(minLength: 0)
            actionButtons(event, compact: false)
        }
    }

    private func accessoryCircular(_ event: SnapshotEvent) -> some View {
        Gauge(value: progress(for: event)) {
            Image(systemName: event.symbol)
        } currentValueLabel: {
            Text(timerInterval: event.startDate...event.endDate, countsDown: event.isCountDown)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .lineLimit(1)
        }
        .gaugeStyle(.accessoryCircularCapacity)
    }

    private func accessoryRectangular(_ event: SnapshotEvent) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(event.title, systemImage: event.symbol)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
            Text(timerInterval: event.startDate...event.endDate, countsDown: event.isCountDown)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
        }
    }

    private func accessoryInline(_ event: SnapshotEvent) -> some View {
        Text(event.title)
            + Text(" ")
            + Text(timerInterval: event.startDate...event.endDate, countsDown: event.isCountDown)
    }

    private var empty: some View {
        VStack(spacing: 6) {
            Image(systemName: "plus.circle.dashed")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text("widget.addEvent")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - 片段

    @ViewBuilder
    private func actionButtons(_ event: SnapshotEvent, compact: Bool) -> some View {
        HStack(spacing: 10) {
            Button(intent: CompleteEventIntent(eventID: event.id)) {
                if compact {
                    Image(systemName: "checkmark.circle.fill")
                } else {
                    Label("widget.done", systemImage: "checkmark.circle.fill")
                }
            }
            .font(.body.weight(.medium))
            .buttonStyle(.plain)
            .foregroundStyle(event.accent.color)

            Button(intent: SnoozeEventIntent(eventID: event.id, minutes: 10)) {
                Label("widget.snooze", systemImage: "clock.arrow.circlepath")
                    .labelStyle(.iconOnly)
                    .font(.body.weight(.medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
    }

    private func progress(for event: SnapshotEvent) -> Double {
        let total = event.endDate.timeIntervalSince(event.startDate)
        guard total > 0 else { return 0 }
        let elapsed = Date().timeIntervalSince(event.startDate)
        return min(max(elapsed / total, 0), 1)
    }
}
