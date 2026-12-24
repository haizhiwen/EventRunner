import Foundation
import WidgetKit

/// 事件存储。
///
/// 刻意用 JSON 文件而不是 SwiftData：
/// 1. 事件量级很小（几十条），JSON 完全够用；
/// 2. App Intent、App、Widget 三个进程都能无副作用地读写，不引入 ModelContext 跨进程并发问题；
/// 3. Widget 侧只读快照文件即可，不必开库；
/// 4. 以后要换 SwiftData 只需替换本文件实现，调用方一行都不用改。
actor SharedStore {
    static let shared = SharedStore()

    private var instances: [EventInstance]
    private let fileURL: URL

    init(fileURL: URL = AppGroup.url(for: AppGroup.File.events)) {
        self.fileURL = fileURL
        self.instances = Self.load(from: fileURL)
    }

    // MARK: - 读

    func allInstances() -> [EventInstance] {
        instances.sorted { $0.endDate < $1.endDate }
    }

    func instance(id: UUID) -> EventInstance? {
        instances.first { $0.id == id }
    }

    func activeInstances() -> [EventInstance] {
        instances.filter(\.isActive).sorted { $0.endDate < $1.endDate }
    }

    // MARK: - 写

    @discardableResult
    func upsert(_ instance: EventInstance) -> EventInstance {
        if let index = instances.firstIndex(where: { $0.id == instance.id }) {
            instances[index] = instance
        } else {
            instances.append(instance)
        }
        persist()
        return instance
    }

    func remove(id: UUID) {
        instances.removeAll { $0.id == id }
        persist()
    }

    /// 完成一次。周期重复类事件会自动续到下一轮。
    func complete(id: UUID, at date: Date = Date()) {
        guard let index = instances.firstIndex(where: { $0.id == id }) else { return }
        var instance = instances[index]
        instance.counter += 1
        instance.lastCompletedAt = date
        if instance.kind.supportsAutoAdvance {
            let step = instance.repeatRule.frequency == .daily
                ? 86_400
                : max(60, instance.endDate.timeIntervalSince(instance.startDate))
            instance.startDate = date
            instance.endDate = date.addingTimeInterval(step)
            instance.isActive = true
        } else {
            instance.isActive = false
        }
        instances[index] = instance
        persist()
    }

    func snooze(id: UUID, by seconds: TimeInterval, at date: Date = Date()) {
        guard let index = instances.firstIndex(where: { $0.id == id }) else { return }
        var instance = instances[index]
        instance.endDate = date.addingTimeInterval(seconds)
        instance.isActive = true
        instances[index] = instance
        persist()
    }

    /// 重新开始一个已经结束的事件：按原来的时长重新计时。
    func restart(id: UUID, at date: Date = Date()) {
        guard let index = instances.firstIndex(where: { $0.id == id }) else { return }
        var instance = instances[index]
        let duration = max(60, instance.endDate.timeIntervalSince(instance.startDate))
        instance.startDate = date
        instance.endDate = date.addingTimeInterval(duration)
        instance.isActive = true
        instances[index] = instance
        persist()
    }

    func activate(id: UUID) {
        guard let index = instances.firstIndex(where: { $0.id == id }) else { return }
        instances[index].isActive = true
        persist()
    }

    func deactivate(id: UUID) {
        guard let index = instances.firstIndex(where: { $0.id == id }) else { return }
        instances[index].isActive = false
        persist()
    }

    // MARK: - 快照投影

    /// 把活动事件投影成 Widget 快照。Widget 只读这个文件，不碰主存储。
    func refreshSnapshot() {
        let snapshot = WidgetSnapshot(
            generatedAt: Date(),
            events: activeInstances().map { SnapshotEvent($0) }
        )
        SnapshotStore.write(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - 持久化

    private func persist() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(instances) {
            try? data.write(to: fileURL, options: .atomic)
        }
        refreshSnapshot()
    }

    private static func load(from url: URL) -> [EventInstance] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([EventInstance].self, from: data)) ?? []
    }
}
