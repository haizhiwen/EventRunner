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

    /// 本地化后的标题与描述。title/detail 存的是本地化 key，
    /// 真正创建事件时会把当时的文案固化进 EventInstance.title。
    var localizedTitle: String { L10n.string(title) }
    var localizedDetail: String { L10n.string(detail) }
}

enum TemplateCatalog {
    static let all: [EventTemplate] = [
        EventTemplate(
            id: "exam",
            title: "template.exam.title",
            detail: "template.exam.detail",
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
            title: "template.class.title",
            detail: "template.class.detail",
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
            title: "template.medication.title",
            detail: "template.medication.detail",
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
            title: "template.feeding.title",
            detail: "template.feeding.detail",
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
            title: "template.rest.title",
            detail: "template.rest.detail",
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
            title: "template.ferment.title",
            detail: "template.ferment.detail",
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
            title: "template.pet.title",
            detail: "template.pet.detail",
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
            title: "template.custom.title",
            detail: "template.custom.detail",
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
