import Foundation
import SwiftUI

/// 取本地化文案。
///
/// 两条规则：
/// 1. 这里的 key 一定是**字符串变量**，不能直接丢给 SwiftUI 的 `Text(_:)`——
///    那样会被当成逐字文本直接显示 key 本身，要显式构造 LocalizedStringKey。
/// 2. 用 `NSLocalizedString` 而不是硬编码字典：这样同一个 key 在 App、
///    小组件扩展、控制中心控件里走的是各自 bundle 的本地化表，
    /// 系统语言切换时也会跟着变。
enum L10n {
    /// 取一条文案。找不到 key 时原样返回 key，方便一眼看出漏了哪条。
    static func string(_ key: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: .main, value: key, comment: "")
    }

    /// 取一条带占位符的文案，例如 "每 %d 天"。
    static func string(_ key: String, _ arguments: CVarArg...) -> String {
        let format = NSLocalizedString(key, tableName: nil, bundle: .main, value: key, comment: "")
        return String(format: format, arguments: arguments)
    }

    /// 给 SwiftUI 用的构造：把字符串变量转成可本地化的 key。
    static func key(_ key: String) -> LocalizedStringKey {
        LocalizedStringKey(key)
    }
}
