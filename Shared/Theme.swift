import SwiftUI
import DeviceActivity

/// Màu mẫu B (chỉ dùng trong app và Report extension).
enum Theme {
    static let bg = Color(hex: 0x0E0F11)
    static let card = Color(hex: 0x1A1C1F)
    static let sheetCard = Color(hex: 0x23262A)
    static let button = Color(hex: 0x33373C)
    static let ringTrack = Color(hex: 0x24272B)
    static let text = Color(hex: 0xF2F3F4)
    static let sub = Color(hex: 0xA0A6AD)
    static let accent = Color(hex: 0xF5A524)
    static let onAccent = Color(hex: 0x1A1200)
    static let warn = Color(hex: 0xFF9B7A)
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

extension DeviceActivityReport.Context {
    static let today = Self("today")
}
