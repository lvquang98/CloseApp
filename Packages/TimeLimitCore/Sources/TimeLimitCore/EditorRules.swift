import Foundation

public enum EditorRules {
    /// Bước −/+ trong bảng "Giới hạn mới": 15 phút, kẹp trong khoảng 15–480.
    public static func step(_ m: Int, up: Bool) -> Int {
        LimitRules.clamp(m + (up ? LimitRules.step : -LimitRules.step))
    }

    public static let presets: [(minutes: Int, label: String)] = [
        (15, "15p"), (30, "30p"), (60, "1 giờ"), (120, "2 giờ"),
    ]
}
