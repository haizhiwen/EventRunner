import Foundation

/// 周期规则。
struct RepeatRule: Codable, Hashable, Sendable {
    enum Frequency: String, Codable, CaseIterable, Sendable, Identifiable {
        case none, daily, everyNDays, weekly
        var id: String { rawValue }
        /// 本地化 key，实际文案见 Localizable.strings。
        var displayName: String {
            switch self {
            case .none: "repeat.none"
            case .daily: "repeat.daily"
            case .everyNDays: "repeat.everyNDays"
            case .weekly: "repeat.weekly"
            }
        }
    }

    var frequency: Frequency = .none
    var intervalDays: Int = 1
    /// 每天触发几次（用于吃药这类场景）。
    var occurrencesPerDay: Int = 1

    var isRepeating: Bool { frequency != .none }
}

/// 用户创建的真实事件。
struct EventInstance: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var templateID: String
    var title: String
    var symbol: String
    var accent: AccentPalette
    var kind: EventKind
    var startDate: Date
    var endDate: Date
    var repeatRule: RepeatRule = RepeatRule()
    var counter: Int = 0
    var isActive: Bool = false
    var lastCompletedAt: Date?
    var note: String = ""

    var template: EventTemplate? { TemplateCatalog.template(id: templateID) }

    var hasStarted: Bool { startDate <= Date() }
    var isExpired: Bool { endDate <= Date() }

    /// 实时活动单个最长 8 小时，长期事件不进实时活动。
    var fitsLiveActivity: Bool {
        endDate.timeIntervalSinceNow <= 8 * 3_600
    }
}
