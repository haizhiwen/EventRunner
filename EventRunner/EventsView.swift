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
                        Label("events.empty.title", systemImage: "tray")
                    } description: {
                        Text("events.empty.hint")
                    } actions: {
                        Button("events.empty.action") { path.append(.picker) }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    List {
                        Section {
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
                                        Label("events.delete", systemImage: "trash")
                                    }
                                    Button {
                                        Task { await model.complete(instance) }
                                    } label: {
                                        Label("events.done", systemImage: "checkmark")
                                    }
                                    .tint(instance.accent.color)
                                }
                            }
                        } footer: {
                            AddEventRow {
                                path.append(.picker)
                            }
                            .padding(.top, 10)
                        }
                    }
                }
            }
            .navigationTitle("events.title")
            .navigationDestination(for: EventsRoute.self) { route in
                switch route {
                case .picker:
                    TemplatePickerView(model: model) { template in
                        path.append(.editor(template))
                    }
                    // 二级页面：隐藏底部标签栏
                    .toolbar(.hidden, for: .tabBar)
                case .editor(let template):
                    // 推入导航栈：返回交给系统返回键，不再重复放"取消"
                    EventEditorView(template: template, model: model, showsCancelButton: false)
                    // 二级页面：隐藏底部标签栏
                    .toolbar(.hidden, for: .tabBar)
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

/// 列表底部的「添加事件」行。
///
/// 放在 table view 的 footer 上，图标尺寸、标题字号、行高都与 EventRow 对齐，
/// 视觉上就是一条普通 cell，只是内容是"新建"。
struct AddEventRow: View {
    let action: () -> Void

    /// List 默认把 footer 内容内缩到与 cell 图标对齐（实测 36pt），
    /// 而上方卡片的左右边缘在 16pt。要让这一行看起来属于同一张卡片，
    /// 背景要向两侧各外扩 20pt，同时用等量内缩把图标拉回 36pt。
    private static let cardOverflow: CGFloat = 20

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 38, height: 38)
                    .background(
                        Color.accentColor.opacity(0.14),
                        in: RoundedRectangle(cornerRadius: 11)
                    )

                Text("events.add")
                    .font(.headline)
                    .foregroundStyle(Color.accentColor)

                Spacer()
            }
            .padding(.leading, Self.cardOverflow)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.trailing, Self.cardOverflow * 2)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
        .padding(.horizontal, -Self.cardOverflow)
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
