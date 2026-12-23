import Foundation
import UserNotifications

/// 本地通知。零服务器方案里，本地通知是唯一可靠的提醒通道。
///
/// 注意：本地通知只能"提醒"用户，不能在 App 挂起时执行代码去更新实时活动。
enum NotificationScheduler {
    static func requestAuthorization() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge]
        )
    }

    static func schedule(for instance: EventInstance) async {
        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = instance.title
        content.body = "时间到了"
        content.sound = .default

        let interval = instance.endDate.timeIntervalSinceNow
        guard interval > 0 else { return }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(
            identifier: "event-\(instance.id.uuidString)",
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    static func cancel(eventID: UUID) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["event-\(eventID.uuidString)"])
    }
}
