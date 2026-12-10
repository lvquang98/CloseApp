import XCTest
@testable import TimeLimitCore

final class EventPlannerTests: XCTestCase {
    private func limit(minutes: Int) -> Limit {
        Limit(id: UUID(), kind: .app, tokenData: Data([1]), minutesPerDay: minutes, mode: .hide)
    }

    func test_events_threePerLimit() {
        let l = limit(minutes: 60)
        let e = EventPlanner.events(for: [l])
        XCTAssertEqual(e.map(\.kind), [.warn5, .warn1, .limit])
        XCTAssertEqual(e.map(\.thresholdMinutes), [55, 59, 60])
        XCTAssertEqual(e[2].name, "limit-\(l.id.uuidString)")
        XCTAssertEqual(e[0].name, "warn5-\(l.id.uuidString)")
        XCTAssertTrue(e.allSatisfy { $0.limitID == l.id })
    }

    func test_events_minimum15_stillHasWarnings() {
        XCTAssertEqual(EventPlanner.events(for: [limit(minutes: 15)]).map(\.thresholdMinutes), [10, 14, 15])
    }

    func test_events_orderFollowsLimits() {
        let a = limit(minutes: 30), b = limit(minutes: 45)
        let ids = EventPlanner.events(for: [a, b]).map(\.limitID)
        XCTAssertEqual(ids, [a.id, a.id, a.id, b.id, b.id, b.id])
    }

    func test_parse_roundTrip() {
        for e in EventPlanner.events(for: [limit(minutes: 60)]) {
            let p = EventPlanner.parse(e.name)
            XCTAssertEqual(p?.kind, e.kind)
            XCTAssertEqual(p?.limitID, e.limitID)
        }
    }

    func test_parse_garbage_returnsNil() {
        XCTAssertNil(EventPlanner.parse("abc"))
        XCTAssertNil(EventPlanner.parse("limit-notauuid"))
        XCTAssertNil(EventPlanner.parse("other-\(UUID().uuidString)"))
    }
}
