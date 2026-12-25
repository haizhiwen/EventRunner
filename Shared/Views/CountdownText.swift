import SwiftUI

/// 统一的倒计时文案。超过一天时显示"3 天 03:59:59"，不足一天时显示"45:00"。
///
/// 与 `CountdownParts.timerRange` 配套使用：
/// 天数是静态计算的，秒数由系统的 timer 渲染，因此锁屏/后台也能实时走秒。
struct CountdownText: View {
    let start: Date
    let end: Date
    var countsDown: Bool = true
    var font: Font = .system(.title2, design: .rounded).weight(.bold)
    var dayUnitSize: CGFloat = 0.5

    private var days: Int {
        CountdownParts.wholeDays(from: start, to: end)
    }

    private var range: ClosedRange<Date> {
        CountdownParts.timerRange(from: start, to: end)
    }

    var body: some View {
        if days > 0 {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text("\(days)")
                Text("countdown.dayUnit")
                    .font(.system(size: dayUnitSize, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
                Text(timerInterval: range, countsDown: countsDown)
            }
            .font(font)
            .monospacedDigit()
        } else {
            Text(timerInterval: range, countsDown: countsDown)
                .font(font)
                .monospacedDigit()
        }
    }
}
