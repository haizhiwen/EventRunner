import SwiftUI
import UIKit
import UserNotifications

struct SettingsView: View {
    let model: EventsModel

    @State private var notificationsEnabled = NotificationScheduler.isEnabled
    @State private var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @State private var path: [SettingsRoute] = []

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack(path: $path) {
            ScrollViewReader { proxy in
                Form {
                    Section("提醒") {
                        Toggle("到点本地通知", isOn: $notificationsEnabled)
                            .onChange(of: notificationsEnabled) { _, newValue in
                                Task {
                                    await NotificationScheduler.setEnabled(newValue)
                                    await NotificationScheduler.resync(with: model.instances)
                                }
                            }
                        LabeledContent("通知权限", value: authorizationText)
                        if authorizationStatus == .denied {
                            Button("去系统设置开启通知") { openSystemSettings() }
                                .font(.callout)
                        }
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
                    .id("widgetSection")

                    Section("关于") {
                        LabeledContent("版本", value: "1.0 (1)")
                        LabeledContent("数据", value: "全部保存在本机")
                        NavigationLink(value: SettingsRoute.privacy) {
                            Label("隐私政策", systemImage: "hand.raised")
                        }
                        .id("privacyRow")
                        // 提示放在「隐私政策」行之后，所以不能写"全文如下"——这里只陈述事实。
                        Text("本应用不收集任何信息，也不进行追踪。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .navigationTitle("设置")
                .navigationDestination(for: SettingsRoute.self) { route in
                    switch route {
                    case .privacy:
                        PrivacyPolicyView(url: AppInfo.privacyPolicyURL)
                            // 二级页面：隐藏底部标签栏
                            .toolbar(.hidden, for: .tabBar)
                    }
                }
                .task {
                    #if DEBUG
                    // 启动参数 -showPrivacy 直接进隐私政策页
                    if UserDefaults.standard.string(forKey: "showPrivacy") != nil {
                        path.append(.privacy)
                    }
                    #endif

                    await refreshAuthorizationStatus()

                    // 等设置页稳定后再预热 WebKit：
                    // 首次创建 WKWebView 的那笔主线程开销，不要打在转场动画上。
                    Task {
                        try? await Task.sleep(for: .milliseconds(600))
                        WebKitWarmUp.run()
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    // 从系统设置里改完权限回到 App，状态要重新读一次
                    guard phase == .active else { return }
                    Task { await refreshAuthorizationStatus() }
                }
                .onAppear {
                    #if DEBUG
                    // 启动参数 -scrollPrivacy：滚到「小组件」分区顶部，让「关于」里的
                    // 隐私政策入口完整露出（拍商店截图用）
                    if UserDefaults.standard.string(forKey: "scrollPrivacy") != nil {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            proxy.scrollTo("widgetSection", anchor: .top)
                        }
                    }
                    #endif
                }
            }
        }
    }

    enum SettingsRoute: Hashable {
        case privacy
    }

    private var authorizationText: String {
        switch authorizationStatus {
        case .authorized: "已允许"
        case .provisional: "仅静默推送"
        case .denied: "已拒绝"
        case .ephemeral: "临时允许"
        case .notDetermined: "尚未询问"
        @unknown default: "未知"
        }
    }

    private func refreshAuthorizationStatus() async {
        authorizationStatus = await NotificationScheduler.authorizationStatus()
    }

    private func openSystemSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            openURL(url)
        }
    }
}
