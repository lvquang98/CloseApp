import Foundation

public enum EventKind: String, CaseIterable {
    case warn5, warn1, limit
}

public struct PlannedEvent: Equatable {
    public let name: String
    public let limitID: UUID
    public let kind: EventKind
    public let thresholdMinutes: Int

    public init(name: String, limitID: UUID, kind: EventKind, thresholdMinutes: Int) {
        self.name = name
        self.limitID = limitID
        self.kind = kind
        self.thresholdMinutes = thresholdMinutes
    }
}

public enum EventPlanner {
    /// Mỗi giới hạn tạo các sự kiện theo thứ tự: còn 5 phút, còn 1 phút, hết giờ.
    public static func events(for limits: [Limit]) -> [PlannedEvent] {
        limits.flatMap { limit -> [PlannedEvent] in
            let total = limit.minutesPerDay
            var result: [PlannedEvent] = []
            if total > 5 { result.append(make(.warn5, limit.id, total - 5)) }
            if total > 1 { result.append(make(.warn1, limit.id, total - 1)) }
            result.append(make(.limit, limit.id, total))
            return result
        }
    }

    public static func parse(_ name: String) -> (kind: EventKind, limitID: UUID)? {
        guard let dash = name.firstIndex(of: "-") else { return nil }
        guard let kind = EventKind(rawValue: String(name[..<dash])),
              let id = UUID(uuidString: String(name[name.index(after: dash)...])) else { return nil }
        return (kind, id)
    }

    private static func make(_ kind: EventKind, _ id: UUID, _ minutes: Int) -> PlannedEvent {
        PlannedEvent(name: "\(kind.rawValue)-\(id.uuidString)", limitID: id, kind: kind, thresholdMinutes: minutes)
    }
}
