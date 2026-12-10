import Foundation

public enum LimitStatus: Equatable {
    case remaining(Int), locked, hidden, needsRepick
}

public enum Summary {
    public static func status(limit: Limit, usedMinutes: Int?, isBlocked: Bool, tokenValid: Bool) -> LimitStatus {
        if !tokenValid { return .needsRepick }
        if isBlocked { return limit.effectiveMode == .hide ? .hidden : .locked }
        return .remaining(max(0, limit.minutesPerDay - (usedMinutes ?? 0)))
    }

    public static func ring(limits: [Limit], used: [UUID: Int]) -> (remaining: Int, total: Int, fraction: Double) {
        let total = limits.reduce(0) { $0 + $1.minutesPerDay }
        let remaining = limits.reduce(0) { $0 + max(0, $1.minutesPerDay - (used[$1.id] ?? 0)) }
        return (remaining, total, total == 0 ? 0 : Double(remaining) / Double(total))
    }
}
