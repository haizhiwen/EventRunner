import Foundation

/// 模板描述符：整个产品是数据驱动的。
///
/// 新增一个场景模板 = 在 TemplateCatalog 里加一条配置 + 必要时加一段文案，
/// 不需要改 UI 布局、不需要改 Intent、不需要改 Widget。
struct EventTemplate: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let kind: EventKind
    let accent: AccentPalette
    /// 新建事件时的默认时长（秒）。定点倒计时表示默认提前多久。
    let defaultDuration: TimeInterval
    /// 是否带计数器（次数统计）。
    let supportsCounter: Bool
    /// 是否支持周期重复。
    let supportsRepeating: Bool
    /// 免费版还是付费版才可见。
    let isPremium: Bool
}

enum TemplateCatalog {
    static let all: [EventTemplate] = [
        EventTemplate(
            id: "exam",
            title: "考试倒计时",
            detail: "倒到开考时刻，自动推算入场时间",
            symbol: "calendar.badge.clock",
            kind: .countdownToDate,
            accent: .indigo,
            defaultDuration: 7 * 86_400,
            supportsCounter: false,
            supportsRepeating: false,
            isPremium: false
        ),
        EventTemplate(
            id: "class",
            title: "下节课",
            detail: "课程、航班、会议开场倒计时",
            symbol: "clock.badge",
            kind: .countdownToDate,
            accent: .blue,
            defaultDuration: 50 * 60,
            supportsCounter: false,
            supportsRepeating: false,
            isPremium: false
        ),
        EventTemplate(
            id: "medication",
            title: "服药提醒",
            detail: "完成一次自动续到下一轮",
            symbol: "pills",
            kind: .intervalTimer,
            accent: .teal,
            defaultDuration: 8 * 3_600,
            supportsCounter: true,
            supportsRepeating: true,
            isPremium: false
        ),
        EventTemplate(
            id: "feeding",
            title: "宝宝喂养",
            detail: "喂养与睡眠间隔，成长记录",
            symbol: "drop.fill",
            kind: .intervalTimer,
            accent: .pink,
            defaultDuration: 3 * 3_600,
            supportsCounter: true,
            supportsRepeating: true,
            isPremium: false
        ),
        EventTemplate(
            id: "rest",
            title: "组间休息",
            detail: "训练组之间的休息计时",
            symbol: "figure.run",
            kind: .intervalTimer,
            accent: .green,
            defaultDuration: 90,
            supportsCounter: true,
            supportsRepeating: true,
            isPremium: false
        ),
        EventTemplate(
            id: "ferment",
            title: "发酵 / 静置",
            detail: "正计时，记录已经过去多久",
            symbol: "hourglass",
            kind: .countUpTimer,
            accent: .orange,
            defaultDuration: 2 * 3_600,
            supportsCounter: false,
            supportsRepeating: false,
            isPremium: false
        ),
        EventTemplate(
            id: "pet",
            title: "宠物用药",
            detail: "猫狗驱虫、喂药周期",
            symbol: "pawprint.fill",
            kind: .intervalTimer,
            accent: .purple,
            defaultDuration: 24 * 3_600,
            supportsCounter: true,
            supportsRepeating: true,
            isPremium: true
        ),
        EventTemplate(
            id: "custom",
            title: "自定义事件",
            detail: "任何你自己的倒计时或计时",
            symbol: "plus.circle.fill",
            kind: .countdownToDate,
            accent: .red,
            defaultDuration: 3_600,
            supportsCounter: true,
            supportsRepeating: true,
            isPremium: false
        ),
    ]

    static func template(id: String) -> EventTemplate? {
        all.first { $0.id == id }
    }

    static let freeTemplates = all.filter { !$0.isPremium }
}
