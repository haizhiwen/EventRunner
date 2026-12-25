import Foundation
import UserNotifications

/// 本地通知。零服务器方案里，本地通知是唯一可靠的提醒通道。
///
/// 重要认知：**本地通知不需要任何后台模式**。
/// 通知请求一旦交给系统（UNUserNotificationCenter），即使 App 被挂起、
/// 甚至被系统回收，系统也会在到点时送达——这部分由 usernotificationsd 负责。
/// 所以"切到后台收不到通知"不是缺后台权限，而是通知没排上、或者排错了时间。
///
/// 真正会让通知消失的只有两种情况：
/// 1. 用户在多任务界面把 App 划掉（强制退出）——系统会清空待发通知，
///    这条只能靠"重新打开 App 时对账补排"来兜底；
/// 2. 通知只排了一次，事件后来又变了（完成续期、推迟、重新开始），
///    旧的通知请求还在旧的时间点上。
enum NotificationScheduler {
    private static let identifierPrefix = "event-"

    // MARK: - 总开关

    /// 设置页里的"到点本地通知"总开关。默认开。
    private static let enabledKey = "notificationsEnabled"

    static var isEnabled: Bool {
        get { UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: enabledKey) }
    }

    /// 打开/关闭总开关。关掉时把已排的通知全部撤掉。
    static func setEnabled(_ enabled: Bool) async {
        isEnabled = enabled
        guard !enabled else { return }
        await cancelAllScheduled()
    }

    // MARK: - 权限

    static func requestAuthorization() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge]
        )
    }

    /// 当前通知权限状态。设置页展示用。
    static func authorizationStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    #if DEBUG
    /// 调试用：临时以 provisional 方式拿授权。
    ///
    /// provisional 不弹窗、系统直接授予（通知会静默送到通知中心），
    /// 这样在模拟器里也能验证"到底排上没有、到点送没送"。
    /// 仅 Debug 构建，正式包永远不会走到这里。
    static func requestProvisionalAuthorizationForTesting() async {
        let granted = try? await UNUserNotificationCenter.current().requestAuthorization(
            options: [.provisional]
        )
        let status = await authorizationStatus()
        print("[Notification] 调试授权: granted=\(granted ?? false) status=\(status.rawValue)")
    }
    #endif

    // MARK: - 排通知

    /// 给一个事件排一条到点提醒。
    ///
    /// 同 identifier 的请求会被系统整体替换，所以可以放心重复调用：
    /// 重新排一次就等于把旧时间点改成新时间点。
    static func schedule(for instance: EventInstance) async {
        guard isEnabled else { return }
        let interval = instance.endDate.timeIntervalSinceNow
        guard interval > 0 else { return }

        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = instance.title
        content.body = L10n.string("notification.body")
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(
            identifier: identifier(for: instance.id),
            content: content,
            trigger: trigger
        )
        do {
            try await center.add(request)
            #if DEBUG
            print("[Notification] 已排通知: \(instance.title) @ \(instance.endDate.formatted(date: .omitted, time: .shortened))")
            #endif
        } catch {
            print("[Notification] 排通知失败: \(error.localizedDescription)")
        }
    }

    static func cancel(eventID: UUID) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [identifier(for: eventID)])
    }

    // MARK: - 对账

    /// 把"待发通知"和"当前事件列表"对齐。
    ///
    /// 需要对账的场景：
    /// 1. 通知送达后系统会消费掉这条请求，周期事件的下一轮得重新排；
    /// 2. 用户把 App 强制退出时系统清空了待发通知，重新打开要补回来；
    /// 3. 排通知时还没拿到授权（或中途失败）会留下空档。
    ///
    /// 做法：还没结束的事件一律重新排一遍（同 identifier 会覆盖旧的），
    /// 已经结束的事件把残留请求撤掉。
    static func resync(with instances: [EventInstance]) async {
        let center = UNUserNotificationCenter.current()

        guard isEnabled else {
            await cancelAllScheduled()
            return
        }

        let status = await center.notificationSettings().authorizationStatus
        #if DEBUG
        print("[Notification] 对账: 事件 \(instances.count) 个, 权限 \(status.rawValue), 开关 \(isEnabled)")
        #endif
        guard status == .authorized || status == .provisional else { return }

        let now = Date()

        // 撤掉已经结束的事件的残留通知
        let pending = await center.pendingNotificationRequests()
        let stale = pending.map(\.identifier).filter { id in
            guard id.hasPrefix(identifierPrefix) else { return false }
            let raw = String(id.dropFirst(identifierPrefix.count))
            guard let uuid = UUID(uuidString: raw),
                  let instance = instances.first(where: { $0.id == uuid })
            else { return true }
            return instance.endDate <= now
        }
        if !stale.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: stale)
        }

        // 给还没结束的事件重新排一遍（覆盖旧的时间点）
        for instance in instances where instance.endDate > now {
            await schedule(for: instance)
        }
    }

    // MARK: - 内部

    /// 撤掉本 App 排的全部待发通知。
    private static func cancelAllScheduled() async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let ids = pending.map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
        if !ids.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    private static func identifier(for eventID: UUID) -> String {
        identifierPrefix + eventID.uuidString
    }
}
