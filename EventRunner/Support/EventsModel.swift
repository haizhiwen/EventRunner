import Foundation
import Observation

/// 视图层状态。所有写操作都走 SharedStore，写完自动刷新快照并 reload 小组件。
@MainActor
@Observable
final class EventsModel {
    var instances: [EventInstance] = []
    var templates: [EventTemplate] = TemplateCatalog.all

    func load() async {
        instances = await SharedStore.shared.allInstances()
    }

    func save(_ instance: EventInstance) async {
        await SharedStore.shared.upsert(instance)
        await load()
        await NotificationScheduler.resync(with: instances)
    }

    func delete(_ instance: EventInstance) async {
        await LiveActivityCoordinator.endActivity(for: instance.id)
        NotificationScheduler.cancel(eventID: instance.id)
        await SharedStore.shared.remove(id: instance.id)
        await load()
        await NotificationScheduler.resync(with: instances)
    }

    func complete(_ instance: EventInstance) async {
        await SharedStore.shared.complete(id: instance.id)
        await load()

        if instance.kind.supportsAutoAdvance {
            // 周期事件完成即续到下一轮：实时活动不中断，直接接到新一轮
            await LiveActivityCoordinator.startActivity(for: instance.id)
        } else {
            await LiveActivityCoordinator.endActivity(for: instance.id)
        }

        // 下一轮的结束时间变了，通知必须跟着重排，否则到点不会响
        await NotificationScheduler.resync(with: instances)
    }

    func start(_ instance: EventInstance) async {
        if instance.isExpired {
            // 已经结束的事件按原时长重新计时
            await SharedStore.shared.restart(id: instance.id)
        } else {
            await SharedStore.shared.activate(id: instance.id)
        }
        await LiveActivityCoordinator.startActivity(for: instance.id)
        await load()
        await NotificationScheduler.resync(with: instances)
    }

    func snooze(_ instance: EventInstance, by minutes: Int) async {
        await SharedStore.shared.snooze(id: instance.id, by: TimeInterval(minutes * 60))
        await LiveActivityCoordinator.startActivity(for: instance.id)
        await load()
        await NotificationScheduler.resync(with: instances)
    }
}
