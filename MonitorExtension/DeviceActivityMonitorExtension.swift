import Foundation
import DeviceActivity
import ManagedSettings
import FamilyControls
import UserNotifications
import TimeLimitCore

/// Được iOS đánh thức đúng lúc: 00:00 và khi chạm ngưỡng. Không giữ gì trong bộ nhớ giữa các lần gọi.
final class DeviceActivityMonitorExtension: DeviceActivityMonitor {
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        Enforcer.clearAll()
        let today = BlockedState.today(Date(), calendar: .current)
        try? BlockedStateStore(directory: AppGroup.directory).save(BlockedState(day: today, limitIDs: []))
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        guard let parsed = EventPlanner.parse(event.rawValue) else { return }
        let dir = AppGroup.directory
        let limits = LimitStore(directory: dir).load()
        guard let limit = limits.first(where: { $0.id == parsed.limitID }) else { return }

        switch parsed.kind {
        case .limit:
            let store = BlockedStateStore(directory: dir)
            let state = store.load().adding(limit.id, now: Date(), calendar: .current)
            try? store.save(state)
            Enforcer.apply(limits.filter { state.limitIDs.contains($0.id) })
        case .warn5, .warn1:
            let name: String? = limit.kind == .app
                ? TokenCodec.app(limit.tokenData).flatMap { Application(token: $0).localizedDisplayName }
                : nil
            let copy = NotificationCopy.make(kind: parsed.kind, appName: name, mode: limit.effectiveMode)
            let content = UNMutableNotificationContent()
            content.title = copy.title
            content.body = copy.body
            content.sound = .default
            let request = UNNotificationRequest(identifier: event.rawValue, content: content, trigger: nil)
            UNUserNotificationCenter.current().add(request)
        }
    }
}
