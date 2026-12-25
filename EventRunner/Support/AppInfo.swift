import Foundation

/// App 自身的静态信息。
enum AppInfo {
    /// 隐私政策页面，托管在 GitHub Pages（中英双语）。
    /// 中文版：https://haizhiwen.github.io/EventRunner/
    /// 英文版：https://haizhiwen.github.io/EventRunner/en/
    static let privacyPolicyURL = URL(string: "https://haizhiwen.github.io/EventRunner/")!

    /// 主屏图标上的显示名，跟随当前语言。
    /// 中文是「事件倒计时」，英文是「TimerRun」——和商店上架名保持一致。
    static var displayName: String {
        switch LanguageManager.shared.current {
        case .system:
            let preferred = Bundle.main.preferredLocalizations.first ?? ""
            return preferred.hasPrefix("en") ? "TimerRun" : "事件倒计时"
        case .simplifiedChinese:
            return "事件倒计时"
        case .english:
            return "TimerRun"
        }
    }
}
