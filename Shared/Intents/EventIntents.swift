import AppIntents
import Foundation
import WidgetKit

// MARK: - 小组件配置

/// 小组件可选择的事件实体。
@available(iOS 17.0, *)
struct EventEntity: AppEntity, Identifiable, Hashable {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "intent.entity.event")
    static var defaultQuery = EventEntityQuery()

    var id: UUID
    var title: String
    var detail: String
    var endDate: Date

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)", subtitle: "\(detail)")
    }

    init(id: UUID, title: String, detail: String, endDate: Date) {
        self.id = id
        self.title = title
        self.detail = detail
        self.endDate = endDate
    }
}

@available(iOS 17.0, *)
extension EventEntity {
    init(_ instance: EventInstance) {
        let detail = instance.endDate.formatted(
            .dateTime.month(.abbreviated).day().hour().minute()
        )
        self.init(
            id: instance.id,
            title: instance.title,
            detail: detail,
            endDate: instance.endDate
        )
    }
}

@available(iOS 17.0, *)
struct EventEntityQuery: EntityQuery {
    func entities(for identifiers: [EventEntity.ID]) async throws -> [EventEntity] {
        let all = await SharedStore.shared.allInstances()
        return all.filter { identifiers.contains($0.id) }.map { EventEntity($0) }
    }

    func suggestedEntities() async throws -> [EventEntity] {
        let all = await SharedStore.shared.allInstances()
        return all.map { EventEntity($0) }
    }
}

/// 小组件配置：用户在长按小组件里选要显示哪个事件。
@available(iOS 17.0, *)
struct SelectEventIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "intent.select.title"
    static var description = IntentDescription("intent.select.desc")

    @Parameter(title: "intent.entity.event")
    var event: EventEntity?

    init() {}

    init(event: EventEntity?) {
        self.event = event
    }
}

// MARK: - 动作

/// 完成指定事件。
struct CompleteEventIntent: AppIntent {
    static var title: LocalizedStringResource = "intent.complete.title"
    static var description = IntentDescription("intent.complete.desc")
    static var openAppWhenRun = false

    @Parameter(title: "intent.entity.event")
    var eventID: String

    init() {}

    init(eventID: UUID) {
        self.eventID = eventID.uuidString
    }

    func perform() async throws -> some IntentResult {
        guard let id = UUID(uuidString: eventID) else { return .result() }
        await SharedStore.shared.complete(id: id)
        await LiveActivityCoordinator.endActivity(for: id)
        return .result()
    }
}

/// 完成当前最紧急的活动事件。给控制中心控件用，不需要带参数。
struct CompleteNextEventIntent: AppIntent {
    static var title: LocalizedStringResource = "intent.completeNext.title"
    static var description = IntentDescription("intent.completeNext.desc")
    static var openAppWhenRun = false

    init() {}

    func perform() async throws -> some IntentResult {
        let active = await SharedStore.shared.activeInstances()
        guard let next = active.min(by: { $0.endDate < $1.endDate }) else { return .result() }
        await SharedStore.shared.complete(id: next.id)
        await LiveActivityCoordinator.endActivity(for: next.id)
        return .result()
    }
}

/// 推迟事件。
struct SnoozeEventIntent: AppIntent {
    static var title: LocalizedStringResource = "intent.snooze.title"
    static var description = IntentDescription("intent.snooze.desc")
    static var openAppWhenRun = false

    @Parameter(title: "intent.entity.event")
    var eventID: String

    @Parameter(title: "intent.minutes")
    var minutes: Int

    init() {}

    init(eventID: UUID, minutes: Int) {
        self.eventID = eventID.uuidString
        self.minutes = minutes
    }

    func perform() async throws -> some IntentResult {
        guard let id = UUID(uuidString: eventID) else { return .result() }
        await SharedStore.shared.snooze(id: id, by: TimeInterval(max(1, minutes) * 60))
        await LiveActivityCoordinator.startActivity(for: id)
        return .result()
    }
}

/// 启动事件（激活 + 拉起实时活动）。
struct StartEventIntent: AppIntent {
    static var title: LocalizedStringResource = "intent.start.title"
    static var description = IntentDescription("intent.start.desc")
    static var openAppWhenRun = false

    @Parameter(title: "intent.entity.event")
    var eventID: String

    init() {}

    init(eventID: UUID) {
        self.eventID = eventID.uuidString
    }

    func perform() async throws -> some IntentResult {
        guard let id = UUID(uuidString: eventID) else { return .result() }
        await SharedStore.shared.activate(id: id)
        await LiveActivityCoordinator.startActivity(for: id)
        return .result()
    }
}
