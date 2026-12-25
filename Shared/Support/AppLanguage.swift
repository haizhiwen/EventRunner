import Foundation
import SwiftUI

/// App 内可选的语言。
///
/// 简体中文是源语言，English 是第二语言。系统语言两者都不是时按简体中文处理。
enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    /// 跟随系统语言。
    case system
    case simplifiedChinese = "zh-Hans"
    case english = "en"

    var id: String { rawValue }

    /// 本地化 key。语言名一律用该语言自己的写法（iOS 惯例）：
    /// 选英文时中文选项仍然显示"简体中文"，不会变成 "Simplified Chinese"。
    var localizationKey: String {
        switch self {
        case .system: "settings.language.system"
        case .simplifiedChinese: "settings.language.zhHans"
        case .english: "settings.language.en"
        }
    }

    /// 传给 Locale 的标识符，日期、时间、星期都跟着它走。
    var localeIdentifier: String {
        switch self {
        case .system:
            let preferred = Bundle.main.preferredLocalizations.first ?? ""
            if preferred.hasPrefix("zh") { return "zh-Hans" }
            if preferred.hasPrefix("en") { return "en" }
            return "zh-Hans"
        case .simplifiedChinese:
            return "zh-Hans"
        case .english:
            return "en"
        }
    }
}

/// 语言切换的管理器。
///
/// 走 AppleLanguages 覆盖：App 进程内的所有本地化读取都会跟着它走。
/// 它只影响 App 自己的界面；主屏图标下方的名字由系统语言决定，
/// 要一起改得再去系统「设置 → App → 语言」里选一次。
///
/// 切换之后必须重建视图层级：SwiftUI 解析过的本地化字符串会留在内存里，
/// 只改 UserDefaults 不会让已经显示出来的文案换语言。
final class LanguageManager: ObservableObject {
    static let shared = LanguageManager()

    private static let storageKey = "appLanguage"

    @Published private(set) var current: AppLanguage

    private init() {
        #if DEBUG
        // 调试用：-lang en / -lang zh-Hans 直接以某种语言启动（拍商店截图用）。
        // 优先级高于用户设置，因为它走的是启动参数而不是持久化存储。
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-lang"), index + 1 < arguments.count {
            current = AppLanguage(rawValue: arguments[index + 1]) ?? .system
            apply()
            return
        }
        #endif
        let raw = UserDefaults.standard.string(forKey: Self.storageKey) ?? ""
        current = AppLanguage(rawValue: raw) ?? .system
        // 启动时把上次选的语言重新应用一遍：AppleLanguages 只在写入的那次生效，
        // 冷启动后不重写，Bundle.main 会退回系统偏好。
        apply()
    }

    func select(_ language: AppLanguage) {
        UserDefaults.standard.set(language.rawValue, forKey: Self.storageKey)
        apply()
        current = language
    }

    private func apply() {
        switch current {
        case .system:
            // 交回系统决定。注意这也会清掉系统层面为这个 App 设过的语言。
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        case .simplifiedChinese:
            UserDefaults.standard.set(
                [AppLanguage.simplifiedChinese.rawValue],
                forKey: "AppleLanguages"
            )
        case .english:
            UserDefaults.standard.set(
                [AppLanguage.english.rawValue],
                forKey: "AppleLanguages"
            )
        }
    }
}
