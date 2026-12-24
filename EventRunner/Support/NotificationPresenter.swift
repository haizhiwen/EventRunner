import Foundation
import UserNotifications

/// 通知在前台时的呈现策略。
///
/// 不设置 delegate 的话，系统在 App 处于前台时会把通知**静默吞掉**——
/// 不弹横幅、不响铃，用户看起来就是"到点了什么都没发生"。
/// 这里明确要求横幅 + 声音 + 通知中心列表。
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationPresenter()

    /// 必须在 App 启动完成前注册，且实例要一直活着（用 static 持有）。
    static func register() {
        UNUserNotificationCenter.current().delegate = shared
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }
}
