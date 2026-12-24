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
        _title = State(initialValue: template.title)
        _startDate = State(initialValue: now)
        _endDate = State(initialValue: now.addingTimeInterval(template.defaultDuration))
        _frequency = State(initialValue: .none)
    }

    /// 编辑器自身不包 NavigationStack：模板库用 sheet 呈现（外面套一层栈），
    /// 事件页的模板选择页用 push 呈现（外面已经有栈）——两种场景共用同一份表单。
    var body: some View {
        Form {
            Section("名称") {
                TextField("事件名称", text: $title)
            }

            Section("时间") {
                DatePicker("开始", selection: $startDate)
                DatePicker(
                    "结束",
                    selection: $endDate,
                    in: startDate...Date.distantFuture
                )
                if template.kind == .countUpTimer {
                    Text("正计时事件会从开始时刻往后累计。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if template.supportsRepeating {
                Section("重复") {
                    Picker("频率", selection: $frequency) {
                        ForEach(RepeatRule.Frequency.allCases) { option in
                            Text(option.displayName).tag(option)
                        }
                    }
                    if frequency == .everyNDays {
                        Stepper("每 \(intervalDays) 天", value: $intervalDays, in: 1...90)
                    }
                }
            }

            Section {
                HStack {
                    Image(systemName: template.symbol)
                        .foregroundStyle(template.accent.color)
                    VStack(alignment: .leading) {
                        Text(template.title).font(.headline)
                        Text(template.detail).font(.caption).foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("预览")
            }
        }
        .navigationTitle(template.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsCancelButton {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("创建") { create() }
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
            title: title.trimmingCharacters(in: .whitespaces).isEmpty ? template.title : title,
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
