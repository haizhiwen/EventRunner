import SwiftUI

struct EventEditorView: View {
    let template: EventTemplate
    let model: EventsModel

    /// 是否显示"取消"按钮。
    ///
    /// 推入导航栈时系统自带返回键，再加一个"取消"就成了两个返回入口；
    /// 以 sheet 呈现时没有系统返回键，才需要"取消"。两种场景共用同一份表单。
    let showsCancelButton: Bool

    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var frequency: RepeatRule.Frequency
    @State private var intervalDays: Int = 1

    init(template: EventTemplate, model: EventsModel, showsCancelButton: Bool = true) {
        self.template = template
        self.model = model
        self.showsCancelButton = showsCancelButton
        let now = Date()
        _title = State(initialValue: template.localizedTitle)
        _startDate = State(initialValue: now)
        _endDate = State(initialValue: now.addingTimeInterval(template.defaultDuration))
        _frequency = State(initialValue: .none)
    }

    /// 编辑器自身不包 NavigationStack：模板库用 sheet 呈现（外面套一层栈），
    /// 事件页的模板选择页用 push 呈现（外面已经有栈）——两种场景共用同一份表单。
    var body: some View {
        Form {
            Section("editor.section.name") {
                TextField("editor.field.title", text: $title)
            }

            Section("editor.section.time") {
                DatePicker("editor.start", selection: $startDate)
                DatePicker(
                    "editor.end",
                    selection: $endDate,
                    in: startDate...Date.distantFuture
                )
                if template.kind == .countUpTimer {
                    Text("editor.countUpHint")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if template.supportsRepeating {
                Section("editor.section.repeat") {
                    Picker("editor.frequency", selection: $frequency) {
                        ForEach(RepeatRule.Frequency.allCases) { option in
                            Text(L10n.key(option.displayName)).tag(option)
                        }
                    }
                    if frequency == .everyNDays {
                        Stepper(value: $intervalDays, in: 1...90) {
                            Text(L10n.string("editor.everyNDays", intervalDays))
                        }
                    }
                }
            }

            Section {
                HStack {
                    Image(systemName: template.symbol)
                        .foregroundStyle(template.accent.color)
                    VStack(alignment: .leading) {
                        Text(L10n.key(template.title)).font(.headline)
                        Text(L10n.key(template.detail)).font(.caption).foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("editor.preview")
            }
        }
        // 注意：这里必须给「已解析好的文案」，不能给 template.title（那是 key）。
        // navigationTitle 收到 String 会走 StringProtocol 重载，直接把 key 当字面文本显示出来。
        .navigationTitle(template.localizedTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsCancelButton {
                ToolbarItem(placement: .cancellationAction) {
                    Button("editor.cancel") { dismiss() }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("editor.create") { create() }
            }
        }
    }

    private func create() {
        let rule = RepeatRule(
            frequency: frequency,
            intervalDays: intervalDays,
            occurrencesPerDay: 1
        )
        let instance = EventInstance(
            templateID: template.id,
            title: title.trimmingCharacters(in: .whitespaces).isEmpty ? template.localizedTitle : title,
            symbol: template.symbol,
            accent: template.accent,
            kind: template.kind,
            startDate: startDate,
            endDate: endDate,
            repeatRule: rule,
            counter: 0,
            isActive: true
        )
        Task {
            await model.save(instance)
            await NotificationScheduler.requestAuthorization()
            await NotificationScheduler.schedule(for: instance)
            await LiveActivityCoordinator.startActivity(for: instance.id)
            dismiss()
        }
    }
}
