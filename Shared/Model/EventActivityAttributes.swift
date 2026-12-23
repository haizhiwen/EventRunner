import ActivityKit
import Foundation

/// ActivityKit 属性。必须同时被 App 与 Widget Extension 引用，所以放在 Shared。
struct EventActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var title: String
        var symbol: String
        var accent: AccentPalette
        var endDate: Date
        var isCountDown: Bool
        var counter: Int
    }

    var eventID: UUID
    var startDate: Date
}
