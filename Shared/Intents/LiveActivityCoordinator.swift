import ActivityKit
import Foundation

/// 实时活动生命周期管理。
///
/// 零服务器下的三条硬规则：
/// 1. 实时活动只能用本地状态驱动，不用 push update；
/// 2. 单个活动最长 8 小时，超时的事件不进实时活动；
/// 3. App 挂起后系统不保证在阶段边界刷新，所以每次回到前台都要按当前时间重算并同步。
enum LiveActivityCoordinator {
    static func startActivity(for eventID: UUID) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard let instance = await SharedStore.shared.instance(id: eventID) else { return }
        guard instance.fitsLiveActivity else { return }

        let content = ActivityContent(
            state: state(for: instance),
            staleDate: instance.endDate.addingTimeInterval(60)
        )

        // 已有对应活动就更新，不要重建（重建会丢动画位置）。
        for activity in Activity<EventActivityAttributes>.activities
        where activity.attributes.eventID == eventID {
            await activity.update(content)
            return
        }

        let attributes = EventActivityAttributes(
            eventID: instance.id,
            startDate: instance.startDate
        )
        do {
            _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
        } catch {
            print("[LiveActivity] request failed: \(error)")
        }
    }

    static func endActivity(for eventID: UUID) async {
        for activity in Activity<EventActivityAttributes>.activities
        where activity.attributes.eventID == eventID {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    static func endAll() async {
        for activity in Activity<EventActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    /// App 回到前台时按当前时间重算并同步所有活动。
    static func syncAll() async {
        let instances = await SharedStore.shared.allInstances()
        let activeIDs = Set(instances.filter(\.isActive).map(\.id))

        for activity in Activity<EventActivityAttributes>.activities {
            let eventID = activity.attributes.eventID
            guard let instance = instances.first(where: { $0.id == eventID }) else {
                await activity.end(nil, dismissalPolicy: .immediate)
                continue
            }
            if !activeIDs.contains(eventID) {
                await activity.end(nil, dismissalPolicy: .immediate)
            } else {
                await activity.update(
                    ActivityContent(
                        state: state(for: instance),
                        staleDate: instance.endDate.addingTimeInterval(60)
                    )
                )
            }
        }

        // 给没有对应活动的激活事件补上。
        for instance in instances where instance.isActive && instance.fitsLiveActivity {
            let hasActivity = Activity<EventActivityAttributes>.activities
                .contains { $0.attributes.eventID == instance.id }
            if !hasActivity {
                await startActivity(for: instance.id)
            }
        }
    }

    private static func state(for instance: EventInstance) -> EventActivityAttributes.ContentState {
        EventActivityAttributes.ContentState(
            title: instance.title,
            symbol: instance.symbol,
            accent: instance.accent,
            endDate: instance.endDate,
            isCountDown: instance.kind.countsDown,
            counter: instance.counter
        )
    }
}
