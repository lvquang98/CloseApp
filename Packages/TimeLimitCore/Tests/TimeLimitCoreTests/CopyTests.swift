import XCTest
@testable import TimeLimitCore

final class CopyTests: XCTestCase {
    func test_notification_withName() {
        XCTAssertEqual(NotificationCopy.make(kind: .warn5, appName: "TikTok", mode: .hide).title, "Còn 5 phút TikTok")
        XCTAssertEqual(NotificationCopy.make(kind: .warn5, appName: "TikTok", mode: .hide).body, "Hết 5 phút nữa TikTok sẽ ẩn tới 00:00.")
        XCTAssertEqual(NotificationCopy.make(kind: .warn1, appName: "TikTok", mode: .lock).body, "Hết 1 phút nữa TikTok sẽ bị khoá tới 00:00.")
    }

    func test_notification_noName() {
        let c = NotificationCopy.make(kind: .warn5, appName: nil, mode: .hide)
        XCTAssertEqual(c.title, "Còn 5 phút")
        XCTAssertEqual(c.body, "Một app bạn giới hạn sẽ ẩn sau 5 phút nữa.")
    }

    func test_notification_limitKind_isEmpty() {
        let c = NotificationCopy.make(kind: .limit, appName: "TikTok", mode: .hide)
        XCTAssertEqual(c.title, "")
        XCTAssertEqual(c.body, "")
    }

    func test_shield() {
        let s = ShieldCopy.make(appName: "TikTok", minutesPerDay: 60)
        XCTAssertEqual(s.title, "Hết giờ TikTok hôm nay")
        XCTAssertEqual(s.subtitle, "Bạn đã dùng đủ 1 giờ.\nHẹn gặp lại lúc 00:00.")
        XCTAssertEqual(s.button, "Đóng")
        XCTAssertEqual(ShieldCopy.make(appName: nil, minutesPerDay: nil).title, "Hết giờ hôm nay")
        XCTAssertEqual(ShieldCopy.make(appName: nil, minutesPerDay: nil).subtitle, "Hẹn gặp lại lúc 00:00.")
    }
}
