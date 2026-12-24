import SwiftUI

struct EventsView: View {
    let model: EventsModel

    /// 事件页的导航栈：.picker 选模板，.editor 进编辑页。
    @State private var path: [EventsRoute] = []

    private var sorted: [EventInstance] {
        model.instances.sorted { lhs, rhs in
            if lhs.isActive != rhs.isActive { return lhs.isActive }
            return lhs.endDate < rhs.endDate
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if model.instances.isEmpty {
                    ContentUnavailableView {
                        Label("还没有事件", systemImage: "tray")
                    } description: {
                        Text("挑一个场景模板就能开始。")
                    } actions: {
                        Button("选择模板") { path.append(.picker) }
                            .buttonStyle(.borderedProminent)
                    }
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
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        path.append(.picker)
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("新建事件")
                }
            }
            .navigationDestination(for: EventsRoute.self) { route in
                switch route {
                case .picker:
                    TemplatePickerView(model: model) { template in
                        path.append(.editor(template))
                    }
                case .editor(let template):
                    EventEditorView(template: template, model: model)
                }
            }
            .task {
                #if DEBUG
                // 启动参数 -showPicker 进模板选择页；-showEditor <模板id> 直接进编辑页
                if UserDefaults.standard.string(forKey: "showPicker") != nil {
                    path.append(.picker)
                }
                if let raw = UserDefaults.standard.string(forKey: "showEditor"),
                   let template = TemplateCatalog.template(id: raw) {
                    path.append(.editor(template))
                }
                #endif
            }
        }
    }

    enum EventsRoute: Hashable {
        case picker
        case editor(EventTemplate)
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
