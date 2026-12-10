import Foundation

public enum NotificationCopy {
    public static func make(kind: EventKind, appName: String?, mode: LimitMode) -> (title: String, body: String) {
        let minutes: Int
        switch kind {
        case .warn5: minutes = 5
        case .warn1: minutes = 1
        case .limit: return ("", "")
        }
        let verb = mode == .hide ? "ẩn" : "bị khoá"
        if let name = appName, !name.isEmpty {
            return ("Còn \(minutes) phút \(name)", "Hết \(minutes) phút nữa \(name) sẽ \(verb) tới 00:00.")
        }
        return ("Còn \(minutes) phút", "Một app bạn giới hạn sẽ \(verb) sau \(minutes) phút nữa.")
    }
}

public enum ShieldCopy {
    public static func make(appName: String?, minutesPerDay: Int?) -> (title: String, subtitle: String, button: String) {
        let title: String
        if let name = appName, !name.isEmpty { title = "Hết giờ \(name) hôm nay" } else { title = "Hết giờ hôm nay" }
        let subtitle: String
        if let m = minutesPerDay {
            subtitle = "Bạn đã dùng đủ \(DurationFormat.long(m)).\nHẹn gặp lại lúc 00:00."
        } else {
            subtitle = "Hẹn gặp lại lúc 00:00."
        }
        return (title, subtitle, "Đóng")
    }
}
