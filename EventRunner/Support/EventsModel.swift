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
    }

    func delete(_ instance: EventInstance) async {
        await LiveActivityCoordinator.endActivity(for: instance.id)
        await SharedStore.shared.remove(id: instance.id)
        await load()
    }

    func complete(_ instance: EventInstance) async {
        await SharedStore.shared.complete(id: instance.id)
        await LiveActivityCoordinator.endActivity(for: instance.id)
        await load()
    }

    func start(_ instance: EventInstance) async {
        await SharedStore.shared.activate(id: instance.id)
        await LiveActivityCoordinator.startActivity(for: instance.id)
        await load()
    }

    func snooze(_ instance: EventInstance, minutes: Int) async {
        await SharedStore.shared.snooze(id: instance.id, by: TimeInterval(minutes * 60))
        await LiveActivityCoordinator.startActivity(for: instance.id)
        await load()
    }
}
