import SwiftUI

/// 事件页右上角"+"进入的模板选择页。
///
/// 选中模板后回调给调用方，由调用方 push 编辑页——这样本视图不持有导航状态，
/// 既能被事件页复用，也能在别的入口复用。
struct TemplatePickerView: View {
    let model: EventsModel
    let onSelect: (EventTemplate) -> Void

    var body: some View {
        ScrollView {
            TemplateGrid(templates: model.templates, onSelect: onSelect)
        }
        .navigationTitle("picker.title")
        .navigationBarTitleDisplayMode(.inline)
    }
}
