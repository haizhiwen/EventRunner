import Foundation
import SwiftUI

/// 颜色用枚举而不是 Color 本身，保证 Codable 且不会在扩展间引入 SwiftUI 依赖问题。
enum AccentPalette: String, Codable, CaseIterable, Sendable, Identifiable {
    case blue, teal, green, orange, pink, purple, indigo, red

    var id: String { rawValue }

    var hex: String {
        switch self {
        case .blue: "3B82F6"
        case .teal: "14B8A6"
        case .green: "22C55E"
        case .orange: "F97316"
        case .pink: "EC4899"
        case .purple: "A855F7"
        case .indigo: "6366F1"
        case .red: "EF4444"
        }
    }

    var color: Color { Color(hex: hex) }

    var displayName: String {
        switch self {
        case .blue: "蓝"
        case .teal: "青"
        case .green: "绿"
        case .orange: "橙"
        case .pink: "粉"
        case .purple: "紫"
        case .indigo: "靛"
        case .red: "红"
        }
    }
}

extension Color {
    init(hex: String) {
        var raw: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&raw)
        let r = Double((raw >> 16) & 0xFF) / 255
        let g = Double((raw >> 8) & 0xFF) / 255
        let b = Double(raw & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
