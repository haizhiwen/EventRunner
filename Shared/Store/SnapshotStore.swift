import Foundation

/// Widget 侧的快照事件。刻意保持"小"和"值类型"，Widget 进程只读它，不开主存储。
struct SnapshotEvent: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var title: String
    var symbol: String
    var accent: AccentPalette
    var kind: EventKind
    var startDate: Date
    var endDate: Date
    var counter: Int
    var isCountDown: Bool
}

struct WidgetSnapshot: Codable, Sendable {
    var generatedAt: Date
    var events: [SnapshotEvent]
}

extension SnapshotEvent {
    init(_ instance: EventInstance) {
        self.id = instance.id
        self.title = instance.title
        self.symbol = instance.symbol
        self.accent = instance.accent
        self.kind = instance.kind
        self.startDate = instance.startDate
        self.endDate = instance.endDate
        self.counter = instance.counter
        self.isCountDown = instance.kind.countsDown
    }
}

enum SnapshotStore {
    static func read() -> WidgetSnapshot {
        let url = AppGroup.url(for: AppGroup.File.snapshot)
        guard let data = try? Data(contentsOf: url) else {
            return WidgetSnapshot(generatedAt: .distantPast, events: [])
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(WidgetSnapshot.self, from: data))
            ?? WidgetSnapshot(generatedAt: .distantPast, events: [])
    }

    static func write(_ snapshot: WidgetSnapshot) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(snapshot) else { return }
        try? data.write(to: AppGroup.url(for: AppGroup.File.snapshot), options: .atomic)
    }
}
