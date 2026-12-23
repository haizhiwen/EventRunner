import Foundation

/// App Group 容器访问。
///
/// App 与 Widget Extension 通过 App Group 共享数据；Widget 侧只读快照，不直接开库。
enum AppGroup {
    /// 需要改成你自己的 Team ID 对应的 App Group。
    /// 注册位置：Developer Portal -> Certificates, Identifiers & Profiles -> Identifiers -> App Groups
    static let identifier = "group.com.opcyj.eventrunner"

    enum File {
        static let events = "events.json"
        static let snapshot = "widget-snapshot.json"
    }

    /// App Group 容器目录。
    ///
    /// 模拟器或单元测试宿主里 entitlement 未生效时 containerURL 返回 nil，
    /// 这里退回 Application Support，保证 App 仍然可用（只是不跨进程共享）。
    static var containerURL: URL {
        if let shared = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: identifier
        ) {
            return shared
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let fallback = base.appendingPathComponent("EventRunner", isDirectory: true)
        try? FileManager.default.createDirectory(at: fallback, withIntermediateDirectories: true)
        return fallback
    }

    static func url(for name: String) -> URL {
        containerURL.appendingPathComponent(name)
    }
}
