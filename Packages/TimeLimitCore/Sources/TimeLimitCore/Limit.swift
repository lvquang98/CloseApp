import Foundation

/// Cách xử lý khi hết giờ.
public enum LimitMode: String, Codable {
    case lock
    case hide
}

/// Giới hạn áp cho một app hay một nhóm app của iOS.
public enum TargetKind: String, Codable {
    case app
    case category
}

/// Một giới hạn phút/ngày cho một app hoặc một nhóm app.
public struct Limit: Codable, Identifiable, Equatable {
    public let id: UUID
    public var kind: TargetKind
    /// Token của iOS (ApplicationToken / ActivityCategoryToken) đã mã hoá JSON.
    public var tokenData: Data
    public var minutesPerDay: Int
    public var mode: LimitMode

    public init(id: UUID, kind: TargetKind, tokenData: Data, minutesPerDay: Int, mode: LimitMode) {
        self.id = id
        self.kind = kind
        self.tokenData = tokenData
        self.minutesPerDay = minutesPerDay
        self.mode = mode
    }

    /// iOS không ẩn được cả nhóm app, nên nhóm luôn bị khoá.
    public var effectiveMode: LimitMode {
        kind == .category ? .lock : mode
    }
}

public enum LimitRules {
    public static let minMinutes = 15
    public static let maxMinutes = 480
    public static let step = 15
    public static let defaultMinutes = 60

    /// Làm tròn xuống bội số của `step`, rồi kẹp trong [minMinutes, maxMinutes].
    public static func clamp(_ minutes: Int) -> Int {
        let floored = (minutes / step) * step
        return min(maxMinutes, max(minMinutes, floored))
    }
}
