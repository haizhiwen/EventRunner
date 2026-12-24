import SwiftUI

@main
struct EventRunnerApp: App {
    init() {
        // 通知代理和后台任务都必须在 App 启动完成前注册
        NotificationPresenter.register()
        BackgroundRefresh.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
