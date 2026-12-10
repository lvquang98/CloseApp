import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings
import TimeLimitCore

/// Lưu giới hạn và đăng ký ngưỡng với iOS. App không tự đếm giờ.
@MainActor
final class MonitoringService: ObservableObject {
    @Published private(set) var limits: [Limit] = []

    private let center = DeviceActivityCenter()
    private var limitStore: LimitStore { LimitStore(directory: AppGroup.directory) }
    private var blockedStore: BlockedStateStore { BlockedStateStore(directory: AppGroup.directory) }

    init() {
        limits = limitStore.load()
    }

    /// Lưu kết quả của bảng "Giới hạn mới"/"Sửa giới hạn".
    func apply(built: [Limit], replacing: Set<UUID>) throws {
        let merged = LimitMerge.merge(existing: limits, built: built, replacing: replacing)
        try save(merged.limits, removedIDs: merged.removedIDs)
    }

    func save(_ updated: [Limit], removedIDs: Set<UUID>) throws {
        try limitStore.save(updated)
        limits = updated

        // Giới hạn vừa sửa/xoá thì mở lại ngay, không đợi 00:00.
        let state = blockedStore.load().removing(removedIDs)
        try? blockedStore.save(state)
        let stale = state.isStale(now: Date(), calendar: .current)
        Enforcer.apply(stale ? [] : updated.filter { state.limitIDs.contains($0.id) })

        center.stopMonitoring([.daily])
        guard !updated.isEmpty else { return }
        try center.startMonitoring(.daily, during: Self.schedule, events: Self.events(for: updated))
    }

    func delete(_ id: UUID) throws {
        try save(limits.filter { $0.id != id }, removedIDs: [id])
    }

    /// Gọi khi app trở lại foreground. Nếu nửa đêm bị lỡ (máy tắt), mở lại hết.
    func refreshOnActive() {
        let state = blockedStore.load()
        if !state.limitIDs.isEmpty && state.isStale(now: Date(), calendar: .current) {
            Enforcer.clearAll()
            try? blockedStore.save(BlockedState(day: BlockedState.today(Date(), calendar: .current), limitIDs: []))
        }
        limits = limitStore.load()
    }

    private static let schedule = DeviceActivitySchedule(
        intervalStart: DateComponents(hour: 0, minute: 0),
        intervalEnd: DateComponents(hour: 23, minute: 59),
        repeats: true
    )

    private static func events(for limits: [Limit]) -> [DeviceActivityEvent.Name: DeviceActivityEvent] {
        var result: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
        for planned in EventPlanner.events(for: limits) {
            guard let limit = limits.first(where: { $0.id == planned.limitID }) else { continue }
            let threshold = DateComponents(hour: planned.thresholdMinutes / 60, minute: planned.thresholdMinutes % 60)
            let event: DeviceActivityEvent
            switch limit.kind {
            case .app:
                guard let t = TokenCodec.app(limit.tokenData) else { continue }
                event = DeviceActivityEvent(applications: [t], categories: [], webDomains: [], threshold: threshold)
            case .category:
                guard let t = TokenCodec.category(limit.tokenData) else { continue }
                event = DeviceActivityEvent(applications: [], categories: [t], webDomains: [], threshold: threshold)
            }
            result[DeviceActivityEvent.Name(planned.name)] = event
        }
        return result
    }
}
