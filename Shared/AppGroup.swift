import Foundation
import DeviceActivity

enum AppGroup {
    static let id = "group.com.apptimelimit.shared"

    /// Thư mục chung giữa app và các extension (limits.json, blocked.json).
    static var directory: URL {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)
            ?? FileManager.default.temporaryDirectory
    }
}

extension DeviceActivityName {
    /// Một lịch duy nhất 00:00–23:59, lặp mỗi ngày.
    static let daily = Self("daily")
}
