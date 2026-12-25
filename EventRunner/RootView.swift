import SwiftUI

struct RootView: View {
    @State private var model = EventsModel()
    @State private var selection: Int = 0

    /// 语言切换器。切换后要重建视图层级，已经解析过的本地化字符串才会换语言。
    @StateObject private var language = LanguageManager.shared

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView(selection: $selection) {
            TemplatesView(model: model)
                .tabItem { Label("tab.templates", systemImage: "square.grid.2x2") }
                .tag(0)

            EventsView(model: model)
                .tabItem { Label("tab.events", systemImage: "list.bullet") }
                .tag(1)

            SettingsView(model: model)
                .tabItem { Label("tab.settings", systemImage: "gearshape") }
                .tag(2)
        }
        // 切换语言后重建整棵视图树：SwiftUI 解析过的本地化字符串不会自动刷新。
        // 选中的标签页绑定在 RootView 上，重建 TabView 不会把它重置回第一个。
        .id(language.current)
        // 日期、时间、星期跟随语言一起变。
        .environment(\.locale, Locale(identifier: language.current.localeIdentifier))
        .task {
            // 通知权限不在这里申请：系统弹窗会阻塞整个启动流程，
            // 而且 Apple 的最佳实践是"上下文触发"——用户创建第一个事件时再问。
            #if DEBUG
            await DemoData.seedIfRequested()
            WidgetGallery.exportIfRequested()
            // 启动参数 -tab 1 由 NSArgumentDomain 自动注入 UserDefaults
            let requestedTab = UserDefaults.standard.integer(forKey: "tab")
            if requestedTab > 0 { selection = requestedTab }
            // 启动参数 -grantNotifications：临时拿一个不需要弹窗的 provisional 授权，
            // 方便在模拟器里验证通知排得对不对
            if UserDefaults.standard.string(forKey: "grantNotifications") != nil {
                await NotificationScheduler.requestProvisionalAuthorizationForTesting()
            }
            #endif
            await model.load()
            // 回到前台时把实时活动状态按当前时间重新对齐。
            // 零服务器下 App 挂起期间阶段切换不可靠，这里是唯一的对齐点。
            await LiveActivityCoordinator.syncAll()
            // 把待发通知和事件列表对齐一次（补上被系统清空的、过期没排上的）
            await NotificationScheduler.resync(with: model.instances)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                Task {
                    await model.load()
                    await LiveActivityCoordinator.syncAll()
                    await NotificationScheduler.resync(with: model.instances)
                }
            case .background:
                // 进后台时排一次后台刷新任务，把"下一轮该响的提醒"补齐
                BackgroundRefresh.schedule()
            default:
                break
            }
        }
    }
}
