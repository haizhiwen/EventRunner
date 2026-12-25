import SwiftUI

struct TemplatesView: View {
    let model: EventsModel
    @State private var editing: EventTemplate?

    var body: some View {
        NavigationStack {
            ScrollView {
                TemplateGrid(templates: model.templates) { template in
                    editing = template
                }
            }
            .navigationTitle("templates.title")
            .sheet(item: $editing) { template in
                NavigationStack {
                    EventEditorView(template: template, model: model)
                }
            }
            .task {
                #if DEBUG
                // 启动参数 -openTemplate exam 可直接打开指定模板的编辑页
                if let raw = UserDefaults.standard.string(forKey: "openTemplate"),
                   let template = TemplateCatalog.template(id: raw) {
                    editing = template
                }
                #endif
            }
        }
    }
}

/// 模板网格。模板库和事件页的模板选择页共用同一份，保证两处看到的内容一致。
struct TemplateGrid: View {
    let templates: [EventTemplate]
    let onSelect: (EventTemplate) -> Void

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 160), spacing: 12)],
            spacing: 12
        ) {
            ForEach(templates) { template in
                Button {
                    onSelect(template)
                } label: {
                    TemplateCard(template: template)
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
    }
}

struct TemplateCard: View {
    let template: EventTemplate

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: template.symbol)
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(template.accent.color)

            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.key(template.title))
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(L10n.key(template.detail))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                Text(L10n.key(template.kind.displayName))
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(template.accent.color.opacity(0.15), in: Capsule())

                if template.isPremium {
                    Text("PRO")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.orange.opacity(0.2), in: Capsule())
                        .foregroundStyle(.orange)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}
