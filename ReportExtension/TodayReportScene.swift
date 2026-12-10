import DeviceActivity
import FamilyControls
import ManagedSettings
import SwiftUI
import TimeLimitCore

struct TodayRow: Identifiable {
    let id: UUID
    let appToken: ApplicationToken?
    let categoryToken: ActivityCategoryToken?
    let status: LimitStatus
}

struct TodayConfiguration {
    var rows: [TodayRow] = []
    var remaining = 0
    var total = 0
    var fraction = 0.0
}

struct TodayReportScene: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .today
    let content: (TodayConfiguration) -> TodayReportView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> TodayConfiguration {
        let dir = AppGroup.directory
        let limits = LimitStore(directory: dir).load()
        let blockedState = BlockedStateStore(directory: dir).load()
        let blocked: Set<UUID> = blockedState.isStale(now: Date(), calendar: .current) ? [] : blockedState.limitIDs

        // Chỉ cộng giây cho token có trong giới hạn.
        var appSeconds: [ApplicationToken: TimeInterval] = [:]
        var catSeconds: [ActivityCategoryToken: TimeInterval] = [:]
        for await d in data {
            for await segment in d.activitySegments {
                for await cat in segment.categories {
                    if let t = cat.category.token { catSeconds[t, default: 0] += cat.totalActivityDuration }
                    for await app in cat.applications {
                        if let t = app.application.token { appSeconds[t, default: 0] += app.totalActivityDuration }
                    }
                }
            }
        }

        var used: [UUID: Int] = [:]
        var rows: [TodayRow] = []
        for limit in limits {
            let appToken = limit.kind == .app ? TokenCodec.app(limit.tokenData) : nil
            let catToken = limit.kind == .category ? TokenCodec.category(limit.tokenData) : nil
            let valid = appToken != nil || catToken != nil
            var minutes: Int?
            if let t = appToken { minutes = Int((appSeconds[t] ?? 0) / 60) }
            if let t = catToken { minutes = Int((catSeconds[t] ?? 0) / 60) }
            if let m = minutes { used[limit.id] = m }
            let status = Summary.status(limit: limit, usedMinutes: minutes, isBlocked: blocked.contains(limit.id), tokenValid: valid)
            rows.append(TodayRow(id: limit.id, appToken: appToken, categoryToken: catToken, status: status))
        }
        // Giới hạn đang bị chặn coi như đã dùng hết.
        for id in blocked { if let l = limits.first(where: { $0.id == id }) { used[id] = l.minutesPerDay } }
        let ring = Summary.ring(limits: limits, used: used)
        return TodayConfiguration(rows: rows, remaining: ring.remaining, total: ring.total, fraction: ring.fraction)
    }
}
