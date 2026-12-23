import AppIntents
import SwiftUI
import WidgetKit

extension SnapshotEvent {
    static let placeholder = SnapshotEvent(
        id: UUID(),
        title: "服药提醒",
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

/// 小组件只读 App Group 里的快照文件，不开主存储、不做迁移、不发起网络请求。
struct CountdownProvider: AppIntentTimelineProvider {
    typealias Intent = SelectEventIntent

    func placeholder(in context: Context) -> CountdownEntry {
        CountdownEntry(date: Date(), event: .placeholder, isPlaceholder: true)
    }

    func snapshot(for configuration: SelectEventIntent, in context: Context) async -> CountdownEntry {
        makeEntry(for: configuration)
    }

    func timeline(for configuration: SelectEventIntent, in context: Context) async -> Timeline<CountdownEntry> {
        let entry = makeEntry(for: configuration)

        // 倒计时显示由系统的 timerInterval 驱动，不需要每秒 reload。
        // 只在事件结束后刷新一次把状态翻过去，其余时间不消耗刷新预算。
        let deadline = entry.event.map { $0.endDate.addingTimeInterval(30) }
            ?? Date().addingTimeInterval(3_600)
        let nextRefresh = min(deadline, Date().addingTimeInterval(3_600))
        return Timeline(entries: [entry], policy: .after(nextRefresh))
    }

    private func makeEntry(for configuration: SelectEventIntent) -> CountdownEntry {
        let snapshot = SnapshotStore.read()
        let selected = configuration.event.flatMap { selection in
            snapshot.events.first { $0.id == selection.id }
        }
        let event = selected ?? snapshot.events.first
        return CountdownEntry(date: Date(), event: event, isPlaceholder: false)
    }
}

struct CountdownWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "CountdownWidget",
            intent: SelectEventIntent.self,
            provider: CountdownProvider()
        ) { entry in
            CountdownWidgetView(entry: entry)
        }
        .configurationDisplayName("事件倒计时")
        .description("在主屏上跟踪事件倒计时，可以直接完成或推迟。")
    }

    /// iOS 27 新增竖版大尺寸家族。
    ///
    /// 两层判断：
    /// - 编译期 #if compiler(>=6.4) 保证用旧版 SDK（Xcode 16 / iOS 18）也能编译通过，
    ///   否则 WidgetFamily 里根本没有这个 case，直接编译报错；
    /// - 运行期 #available 保证在新系统上才真正启用。
    static var supportedFamilies: [WidgetFamily] {
        #if compiler(>=6.4)
        if #available(iOS 27.0, *) {
            return [.systemSmall, .systemMedium, .systemLarge, .systemExtraLargePortrait]
        }
        #endif
        return [.systemSmall, .systemMedium, .systemLarge]
    }
}

struct CountdownWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CountdownEntry

    var body: some View {
        Group {
            if let event = entry.event {
                switch family {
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
            timerText(event)
                .font(.system(.title2, design: .rounded).weight(.bold))
                .monospacedDigit()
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
                timerText(event)
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .monospacedDigit()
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
                    Text("已完成 \(event.counter) 次")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            timerText(event)
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Text(event.endDate.formatted(.dateTime.month().day().weekday().hour().minute()))
                .font(.caption)
                .foregroundStyle(.secondary)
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
            Text("添加一个事件")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - 片段

    @ViewBuilder
    private func timerText(_ event: SnapshotEvent) -> some View {
        Text(timerInterval: event.startDate...event.endDate, countsDown: event.isCountDown)
    }

    @ViewBuilder
    private func actionButtons(_ event: SnapshotEvent, compact: Bool) -> some View {
        HStack(spacing: 10) {
            Button(intent: CompleteEventIntent(eventID: event.id)) {
                if compact {
                    Image(systemName: "checkmark.circle.fill")
                } else {
                    Label("完成", systemImage: "checkmark.circle.fill")
                }
            }
            .font(.body.weight(.medium))
            .buttonStyle(.plain)
            .foregroundStyle(event.accent.color)

            Button(intent: SnoozeEventIntent(eventID: event.id, minutes: 10)) {
                Label("推迟 10 分钟", systemImage: "clock.arrow.circlepath")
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
