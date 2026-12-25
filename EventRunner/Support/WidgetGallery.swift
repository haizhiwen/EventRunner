import Foundation
import SwiftUI
import WidgetKit

#if DEBUG
/// 把真实的小组件视图渲染成 PNG，用于商店截图。
///
/// 用 -exportWidgetGallery 启动参数触发，产物写入 App 的 Documents/WidgetGallery/。
/// 渲染的是 Shared/Views/CountdownWidgetView.swift 里的同一份视图代码，
/// 所以截图与真实小组件外观一致。
@MainActor
enum WidgetGallery {
    struct Spec {
        let name: String
        let family: WidgetFamily
        let width: CGFloat
        let height: CGFloat
        let event: SnapshotEvent
    }

    static func exportIfRequested() {
        guard ProcessInfo.processInfo.arguments.contains("-exportWidgetGallery") else { return }

        let now = Date()
        let specs: [Spec] = [
            Spec(
                name: "widget-small",
                family: .systemSmall,
                width: 170, height: 170,
                event: SnapshotEvent(
                    id: UUID(), title: L10n.string("template.medication.title"), symbol: "pills", accent: .teal,
                    kind: .intervalTimer, startDate: now,
                    endDate: now.addingTimeInterval(45 * 60), counter: 2, isCountDown: true
                )
            ),
            Spec(
                name: "widget-medium",
                family: .systemMedium,
                width: 364, height: 170,
                event: SnapshotEvent(
                    id: UUID(), title: L10n.string("template.feeding.title"), symbol: "drop.fill", accent: .pink,
                    kind: .intervalTimer, startDate: now,
                    endDate: now.addingTimeInterval(2 * 3_600), counter: 5, isCountDown: true
                )
            ),
            Spec(
                name: "widget-large",
                family: .systemLarge,
                width: 364, height: 382,
                event: SnapshotEvent(
                    id: UUID(), title: L10n.string("template.exam.title"), symbol: "calendar.badge.clock", accent: .indigo,
                    kind: .countdownToDate, startDate: now,
                    endDate: now.addingTimeInterval(3 * 86_400 + 4 * 3_600), counter: 0, isCountDown: true
                )
            ),
        ]

        let outputDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("WidgetGallery", isDirectory: true)
        try? FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        for spec in specs {
            let entry = CountdownEntry(date: now, event: spec.event, isPlaceholder: false)
            let view = CountdownWidgetView(family: spec.family, entry: entry)
                .frame(width: spec.width, height: spec.height)

            let renderer = ImageRenderer(content: view)
            renderer.scale = 3
            renderer.proposedSize = ProposedViewSize(width: spec.width, height: spec.height)

            guard let image = renderer.uiImage, let data = image.pngData() else { continue }
            try? data.write(to: outputDir.appendingPathComponent("\(spec.name).png"))
        }
    }
}
#endif
