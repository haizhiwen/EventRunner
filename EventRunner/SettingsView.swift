import SwiftUI

struct SettingsView: View {
    @State private var notificationsEnabled = true

    var body: some View {
        NavigationStack {
            Form {
                Section("提醒") {
                    Toggle("到点本地通知", isOn: $notificationsEnabled)
                    Text("本地通知是零服务器方案下唯一可靠的提醒通道。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("小组件") {
                    Label("主屏小组件：长按主屏添加「事件倒计时」", systemImage: "square.grid.2x2")
                    Label("锁屏与灵动岛：事件开始后自动出现实时活动", systemImage: "bolt.badge.clock")
                    Label("控制中心：添加「完成下一个事件」控件", systemImage: "switch.2")
                    Text("实时活动由本地时间驱动，事件结束后最长保留 8 小时。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("关于") {
                    LabeledContent("版本", value: "1.0 (1)")
                    LabeledContent("数据", value: "全部保存在本机")
                }
            }
            .navigationTitle("设置")
        }
    }
}
