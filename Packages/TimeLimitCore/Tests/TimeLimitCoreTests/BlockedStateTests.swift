import XCTest
@testable import TimeLimitCore

final class BlockedStateTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!
        return c
    }()

    private func date(_ s: String) -> Date {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = cal.timeZone
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return f.date(from: s)!
    }

    func test_today_usesLocalCalendar() {
        XCTAssertEqual(BlockedState.today(date("2026-12-11 00:30"), calendar: cal), "2026-12-11")
    }

    func test_blocked_staleNextDay() {
        let s = BlockedState(day: "2026-12-10", limitIDs: [UUID()])
        XCTAssertTrue(s.isStale(now: date("2026-12-11 07:00"), calendar: cal))
        XCTAssertFalse(s.isStale(now: date("2026-12-10 23:59"), calendar: cal))
    }

    func test_blocked_addingSameDay_keepsOld() {
        let a = UUID(), b = UUID()
        let s = BlockedState(day: "2026-12-10", limitIDs: [a]).adding(b, now: date("2026-12-10 20:00"), calendar: cal)
        XCTAssertEqual(s, BlockedState(day: "2026-12-10", limitIDs: [a, b]))
    }

    func test_blocked_addingOnNewDay_resetsOld() {
        let a = UUID(), b = UUID()
        let s = BlockedState(day: "2026-12-10", limitIDs: [a]).adding(b, now: date("2026-12-11 08:00"), calendar: cal)
        XCTAssertEqual(s, BlockedState(day: "2026-12-11", limitIDs: [b]))
    }

    func test_blocked_removing() {
        let a = UUID(), b = UUID()
        XCTAssertEqual(BlockedState(day: "d", limitIDs: [a, b]).removing([a]).limitIDs, [b])
    }

    func test_blockedStore_roundTrip() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let s = BlockedState(day: "2026-12-10", limitIDs: [UUID()])
        try BlockedStateStore(directory: dir).save(s)
        XCTAssertEqual(BlockedStateStore(directory: dir).load(), s)
    }

    func test_blockedStore_corrupt_returnsEmpty() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("{".utf8).write(to: dir.appendingPathComponent("blocked.json"))
        XCTAssertEqual(BlockedStateStore(directory: dir).load(), BlockedState(day: "", limitIDs: []))
    }
}
