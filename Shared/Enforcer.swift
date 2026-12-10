import Foundation
import ManagedSettings
import TimeLimitCore

/// Khoá/ẩn app qua một ManagedSettingsStore duy nhất tên "timelimit".
/// Luôn đặt lại toàn bộ từ danh sách đang bị chặn, nên mở khoá một app không ảnh hưởng app khác.
enum Enforcer {
    static let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("timelimit"))

    static func apply(_ blocked: [Limit]) {
        var hidden = Set<Application>()
        var shieldedApps = Set<ApplicationToken>()
        var shieldedCats = Set<ActivityCategoryToken>()
        for limit in blocked {
            switch limit.kind {
            case .app:
                guard let token = TokenCodec.app(limit.tokenData) else { continue }
                if limit.effectiveMode == .hide {
                    hidden.insert(Application(token: token))
                } else {
                    shieldedApps.insert(token)
                }
            case .category:
                if let token = TokenCodec.category(limit.tokenData) { shieldedCats.insert(token) }
            }
        }
        store.application.blockedApplications = hidden.isEmpty ? nil : hidden
        store.shield.applications = shieldedApps.isEmpty ? nil : shieldedApps
        store.shield.applicationCategories = shieldedCats.isEmpty ? nil : .specific(shieldedCats, except: [])
    }

    static func clearAll() {
        store.clearAllSettings()
    }
}

extension Enforcer {
    /// Đọc limits + blocked từ App Group rồi áp lại.
    static func applyFromDisk(now: Date = Date(), calendar: Calendar = .current) {
        let dir = AppGroup.directory
        let limits = LimitStore(directory: dir).load()
        let state = BlockedStateStore(directory: dir).load()
        if state.isStale(now: now, calendar: calendar) {
            clearAll()
            return
        }
        apply(limits.filter { state.limitIDs.contains($0.id) })
    }
}
