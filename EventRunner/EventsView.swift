import SwiftUI

struct EventsView: View {
    let model: EventsModel

    private var sorted: [EventInstance] {
        model.instances.sorted { lhs, rhs in
            if lhs.isActive != rhs.isActive { return lhs.isActive }
            return lhs.endDate < rhs.endDate
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if model.instances.isEmpty {
                    ContentUnavailableView(
                        "还没有事件",
                        systemImage: "tray",
                        description: Text("去「模板」里挑一个场景开始。")
                    )
                } else {
                    List {
                        ForEach(sorted) { instance in
                            EventRow(instance: instance) { action in
                                Task {
                                    switch action {
                                    case .complete: await model.complete(instance)
                                    case .start: await model.start(instance)
                                    }
                                }
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    Task {
                                        NotificationScheduler.cancel(eventID: instance.id)
                                        await model.delete(instance)
                                    }
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                                Button {
                                    Task { await model.complete(instance) }
                                } label: {
                                    Label("完成", systemImage: "checkmark")
                                }
                                .tint(instance.accent.color)
                            }
                        }
                    }
                }
            }
            .navigationTitle("我的事件")
        }
    }

    enum RowAction {
        case complete, start
    }
}

struct EventRow: View {
    let instance: EventInstance
    let onAction: (EventsView.RowAction) -> Void

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: instance.symbol)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(instance.accent.color)
                .frame(width: 38, height: 38)
                .background(instance.accent.color.opacity(0.14), in: RoundedRectangle(cornerRadius: 11))

            VStack(alignment: .leading, spacing: 3) {
                Text(instance.title).font(.headline)
                CountdownText(
                    start: instance.startDate,
                    end: instance.endDate,
                    countsDown: instance.kind.countsDown,
                    font: .system(.subheadline, design: .rounded).weight(.semibold)
                )
                .foregroundStyle(instance.accent.color)
                HStack(spacing: 6) {
                    Text(instance.endDate.formatted(.dateTime.month().day().hour().minute()))
                    if instance.counter > 0 {
                        Text("x\(instance.counter)")
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(.quaternary, in: Capsule())
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                onAction(instance.isActive ? .complete : .start)
            } label: {
                Image(systemName: instance.isActive ? "checkmark.circle.fill" : "play.circle.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(instance.accent.color)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
}
