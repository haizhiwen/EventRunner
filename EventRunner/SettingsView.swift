import SwiftUI
import UIKit
import UserNotifications

struct SettingsView: View {
    let model: EventsModel

    @State private var notificationsEnabled = NotificationScheduler.isEnabled
    @State private var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @State private var path: [SettingsRoute] = []

    /// 语言选择。切换后 LanguageManager 会重建视图树，这里跟着它走。
    @ObservedObject private var language = LanguageManager.shared
    @State private var languageSelection: AppLanguage = LanguageManager.shared.current

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack(path: $path) {
            ScrollViewReader { proxy in
                Form {
                    Section("settings.section.reminders") {
                        Toggle("settings.toggle.notifications", isOn: $notificationsEnabled)
                            .onChange(of: notificationsEnabled) { _, newValue in
                                Task {
                                    await NotificationScheduler.setEnabled(newValue)
                                    await NotificationScheduler.resync(with: model.instances)
                                }
                            }
                        LabeledContent("settings.permission", value: authorizationText)
                        if authorizationStatus == .denied {
                            Button("settings.openSystemSettings") { openSystemSettings() }
                                .font(.callout)
                        }
                        Text("settings.localOnlyHint")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Section("settings.section.widgets") {
                        Label(title: {
                            Text(L10n.string("settings.widget.home", AppInfo.displayName))
                        }, icon: {
                            Image(systemName: "square.grid.2x2")
                        })
                        Label("settings.widget.liveActivity", systemImage: "bolt.badge.clock")
                        Label("settings.widget.controlCenter", systemImage: "switch.2")
                        Text("settings.liveActivityHint")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .id("widgetSection")

                    Section("settings.section.about") {
                        LabeledContent("settings.version", value: "1.0 (1)")
                        LabeledContent("settings.data", value: L10n.string("settings.data.value"))
                        NavigationLink(value: SettingsRoute.privacy) {
                            Label("settings.privacy", systemImage: "hand.raised")
                        }
                        .id("privacyRow")
                        // 提示放在「隐私政策」行之后，所以不能写"全文如下"——这里只陈述事实。
                        Text("settings.privacyHint")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    // 语言单独一块：不加分区标题，避免和 Picker 自己的标题重复成两行「语言」。
                    Section {
                        Picker("settings.section.language", selection: $languageSelection) {
                            ForEach(AppLanguage.allCases) { option in
                                Text(L10n.key(option.localizationKey)).tag(option)
                            }
                        }
                        .pickerStyle(.navigationLink)
                        .onChange(of: languageSelection) { _, newValue in
                            language.select(newValue)
                        }
                        Text("settings.language.hint")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .navigationTitle("settings.title")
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
        case .authorized: L10n.string("permission.authorized")
        case .provisional: L10n.string("permission.provisional")
        case .denied: L10n.string("permission.denied")
        case .ephemeral: L10n.string("permission.ephemeral")
        case .notDetermined: L10n.string("permission.notDetermined")
        @unknown default: L10n.string("permission.unknown")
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
