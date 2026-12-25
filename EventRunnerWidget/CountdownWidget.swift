import AppIntents
import SwiftUI
import WidgetKit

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
            CountdownWidgetView(family: nil, entry: entry)
        }
        .configurationDisplayName("widget.displayName")
        .description("widget.description")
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
