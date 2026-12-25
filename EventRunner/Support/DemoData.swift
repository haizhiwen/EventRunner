import Foundation

#if DEBUG
/// 演示数据。仅 Debug 构建，用 -seedDemoData 启动参数触发。
/// 用途：快速验证事件 -> 快照 -> 小组件 / 实时活动 的完整链路，
/// 以及拍摄 App Store 截图（真实数据比占位图转化率高得多）。
enum DemoData {
    static func seedIfRequested() async {
        guard ProcessInfo.processInfo.arguments.contains("-seedDemoData") else { return }
        let now = Date()
        let presets: [(String, TimeInterval)] = [
            ("medication", 45 * 60),
            ("feeding", 2 * 3_600),
            ("class", 25 * 60),
            ("rest", 90),
        ]

        for (id, duration) in presets {
            guard let template = TemplateCatalog.template(id: id) else { continue }
            let instance = EventInstance(
                templateID: template.id,
                title: template.localizedTitle,
                symbol: template.symbol,
                accent: template.accent,
                kind: template.kind,
                startDate: now,
                endDate: now.addingTimeInterval(duration),
                repeatRule: RepeatRule(
                    frequency: template.supportsRepeating ? .daily : .none,
                    intervalDays: 1,
                    occurrencesPerDay: 1
                ),
                counter: 0,
                isActive: true
            )
            await SharedStore.shared.upsert(instance)
            await LiveActivityCoordinator.startActivity(for: instance.id)
        }
        await SharedStore.shared.refreshSnapshot()
    }
}
#endif
