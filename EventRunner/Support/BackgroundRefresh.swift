import BackgroundTasks
import Foundation

/// 后台刷新任务。
///
/// 用途：把"下一次该响的提醒"在 App 不在前台时也补排上。
///
/// 为什么需要它：本地通知本身不用后台模式就能送达，但有两种情况会丢——
/// 1. 用户把 App 从多任务界面划掉（强制退出），系统会清空全部待发通知；
/// 2. 周期事件的这一轮结束了、需要自动续到下一轮，而 App 没在前台。
///
/// BGAppRefreshTask 由系统择机执行，不是定时器，不能拿它当精确闹钟用——
/// 精确到点的提醒依然只靠本地通知。这里只负责"把队列补齐"。
enum BackgroundRefresh {
    /// 必须和 Info.plist 的 BGTaskSchedulerPermittedIdentifiers 一致。
    static let identifier = "com.opcyj.eventrunner.refresh"

    /// 注册必须在 App 启动完成前调用。
    static func register() {
        // 标识符必须和 Info.plist 的 BGTaskSchedulerPermittedIdentifiers 完全一致，
        // 不一致时系统在注册阶段会直接崩掉。先核对一遍，别拿启动去赌。
        let permitted = Bundle.main
            .object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String] ?? []
        guard permitted.contains(identifier) else {
            print("[BackgroundRefresh] Info.plist 未声明 \(identifier)，跳过后台任务注册")
            return
        }

        BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: nil) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            handle(refreshTask)
        }
    }

    /// 排下一次后台刷新。系统会按自己的节奏择机执行。
    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            print("[BackgroundRefresh] 提交后台刷新失败: \(error.localizedDescription)")
        }
    }

    private static func handle(_ task: BGAppRefreshTask) {
        // 先把下一次排上，避免这一次执行完就没有后续了
        schedule()

        let work = Task {
            await advanceExpiredRepeats()
            await NotificationScheduler.resync(with: await SharedStore.shared.allInstances())
            task.setTaskCompleted(success: true)
        }
        task.expirationHandler = {
            work.cancel()
            task.setTaskCompleted(success: false)
        }
    }

    /// 把"轮次已经结束、但用户没来得及点完成"的周期事件推进到下一轮。
    ///
    /// 只动周期重复类（intervalTimer）：定点倒计时和正计时没有"下一轮"的概念。
    /// 推进时沿用原来的间隔，计数器照常累加。
    private static func advanceExpiredRepeats() async {
        let store = SharedStore.shared
        let instances = await store.allInstances()

        for instance in instances
        where instance.kind.supportsAutoAdvance && instance.isActive && instance.isExpired {
            // 以"本轮原本的结束时刻"作为下一轮的起点，保持原有的节奏
            await store.complete(id: instance.id, at: instance.endDate)
        }

        await store.refreshSnapshot()
    }
}
