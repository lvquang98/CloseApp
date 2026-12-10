import Foundation

/// Một dòng trong bảng "Giới hạn mới".
public struct EditorRow: Identifiable, Equatable {
    public let id: UUID
    public let kind: TargetKind
    public let tokenData: Data
    public var minutes: Int

    public init(id: UUID, kind: TargetKind, tokenData: Data, minutes: Int) {
        self.id = id
        self.kind = kind
        self.tokenData = tokenData
        self.minutes = minutes
    }
}

public enum EditorRows {
    /// Giữ số phút của dòng đã có, dòng mới mặc định `LimitRules.defaultMinutes`, bỏ dòng không còn được chọn.
    public static func sync(_ rows: [EditorRow], with targets: [(kind: TargetKind, data: Data)]) -> [EditorRow] {
        targets.map { t in
            rows.first(where: { $0.kind == t.kind && $0.tokenData == t.data })
                ?? EditorRow(id: UUID(), kind: t.kind, tokenData: t.data, minutes: LimitRules.defaultMinutes)
        }
    }

    public static func build(_ rows: [EditorRow], hide: Bool) -> [Limit] {
        rows.map { Limit(id: $0.id, kind: $0.kind, tokenData: $0.tokenData, minutesPerDay: LimitRules.clamp($0.minutes), mode: hide ? .hide : .lock) }
    }

    public static func rows(from limit: Limit) -> [EditorRow] {
        [EditorRow(id: limit.id, kind: limit.kind, tokenData: limit.tokenData, minutes: limit.minutesPerDay)]
    }
}
