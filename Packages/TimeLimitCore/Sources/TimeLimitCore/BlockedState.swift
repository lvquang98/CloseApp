import Foundation

/// Các giới hạn đang bị khoá/ẩn trong ngày `day` (yyyy-MM-dd theo lịch máy).
public struct BlockedState: Codable, Equatable {
    public var day: String
    public var limitIDs: Set<UUID>

    public init(day: String, limitIDs: Set<UUID>) {
        self.day = day
        self.limitIDs = limitIDs
    }

    public static func today(_ now: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: now)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    public func isStale(now: Date, calendar: Calendar) -> Bool {
        day != Self.today(now, calendar: calendar)
    }

    public func adding(_ id: UUID, now: Date, calendar: Calendar) -> BlockedState {
        let d = Self.today(now, calendar: calendar)
        let base: Set<UUID> = (d == day) ? limitIDs : []
        return BlockedState(day: d, limitIDs: base.union([id]))
    }

    public func removing(_ ids: Set<UUID>) -> BlockedState {
        BlockedState(day: day, limitIDs: limitIDs.subtracting(ids))
    }
}

public struct BlockedStateStore {
    public let fileURL: URL

    public init(directory: URL) {
        self.fileURL = directory.appendingPathComponent("blocked.json")
    }

    public func load() -> BlockedState {
        guard let data = try? Data(contentsOf: fileURL),
              let state = try? JSONDecoder().decode(BlockedState.self, from: data) else {
            return BlockedState(day: "", limitIDs: [])
        }
        return state
    }

    public func save(_ state: BlockedState) throws {
        try JSONEncoder().encode(state).write(to: fileURL, options: .atomic)
    }
}
