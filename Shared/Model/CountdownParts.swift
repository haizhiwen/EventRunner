import Foundation

/// 倒计时的展示拆分。
///
/// SwiftUI 的 `Text(timerInterval:)` 只会显示到小时，超过一天会变成 "75:59:59"，
/// 对考试、演出这类长周期场景非常不友好。这里把「天」单独拆出来，
/// 计时器只负责最后 24 小时内的时间——既能显示"3 天"，又保持秒级实时更新，
/// 而且不依赖 App 在后台运行（由系统渲染）。
enum CountdownParts {
    /// 距离目标还剩几个自然日。
    static func wholeDays(from start: Date, to end: Date, now: Date = Date()) -> Int {
        guard end > now else { return 0 }
        let calendar = Calendar.current
        let from = calendar.startOfDay(for: now)
        let to = calendar.startOfDay(for: end)
        let days = calendar.dateComponents([.day], from: from, to: to).day ?? 0
        return max(days, 0)
    }

    /// 计时器应该覆盖的时间区间。
    /// 不足一天时是完整区间；超过一天时只取最后 24 小时，剩余天数另行显示。
    static func timerRange(from start: Date, to end: Date, now: Date = Date()) -> ClosedRange<Date> {
        let days = wholeDays(from: start, to: end, now: now)
        guard days > 0 else {
            return min(start, end)...max(start, end)
        }
        let calendar = Calendar.current
        let boundary = calendar.date(byAdding: .day, value: days, to: now) ?? end
        let lower = min(max(boundary, start), end)
        return lower...max(lower, end)
    }
}
