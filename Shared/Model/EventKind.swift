import Foundation

/// 事件的时间模型。三种模型对应三套完全不同的交互与呈现逻辑，
/// 也是零服务器约束下实时活动能力边界（见 EventKind.countsDown）。
enum EventKind: String, Codable, CaseIterable, Sendable, Identifiable {
    /// 定点倒计时：倒到某个绝对时刻（考试开场、演出、下节课）。
    case countdownToDate
    /// 周期重复：完成一次自动进入下一轮（吃药、喂养、组间休息）。
    case intervalTimer
    /// 正计时：从开始往后累计（发酵、静置、专注）。
    case countUpTimer

    var id: String { rawValue }

    /// 本地化 key，实际文案见 Localizable.strings。
    var displayName: String {
        switch self {
        case .countdownToDate: "kind.countdown"
        case .intervalTimer: "kind.repeating"
        case .countUpTimer: "kind.countUp"
        }
    }

    var systemImage: String {
        switch self {
        case .countdownToDate: "calendar.badge.clock"
        case .intervalTimer: "repeat"
        case .countUpTimer: "hourglass"
        }
    }

    /// 实时活动里是倒着走还是正着走。
    var countsDown: Bool {
        switch self {
        case .countdownToDate: true
        case .intervalTimer: true
        case .countUpTimer: false
        }
    }

    /// 周期重复类事件才有完成后自动续期的语义。
    var supportsAutoAdvance: Bool { self == .intervalTimer }
}
