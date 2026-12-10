import XCTest
@testable import TimeLimitCore

final class SummaryTests: XCTestCase {
    private func make(_ m: Int, kind: TargetKind = .app, mode: LimitMode = .hide) -> Limit {
        Limit(id: UUID(), kind: kind, tokenData: Data([1]), minutesPerDay: m, mode: mode)
    }

    func test_status() {
        let l60hide = make(60), cat60hide = make(60, kind: .category)
        XCTAssertEqual(Summary.status(limit: l60hide, usedMinutes: 40, isBlocked: false, tokenValid: true), .remaining(20))
        XCTAssertEqual(Summary.status(limit: l60hide, usedMinutes: 60, isBlocked: true, tokenValid: true), .hidden)
        XCTAssertEqual(Summary.status(limit: cat60hide, usedMinutes: 60, isBlocked: true, tokenValid: true), .locked)
        XCTAssertEqual(Summary.status(limit: l60hide, usedMinutes: nil, isBlocked: false, tokenValid: false), .needsRepick)
        XCTAssertEqual(Summary.status(limit: l60hide, usedMinutes: nil, isBlocked: false, tokenValid: true), .remaining(60))
    }

    func test_status_overused_neverNegative() {
        XCTAssertEqual(Summary.status(limit: make(60), usedMinutes: 90, isBlocked: false, tokenValid: true), .remaining(0))
    }

    func test_ring() {
        let a = make(60), b = make(120), c = make(60)
        let r = Summary.ring(limits: [a, b, c], used: [a.id: 70, b.id: 40, c.id: 35])
        XCTAssertEqual(r.remaining, 105)
        XCTAssertEqual(r.total, 240)
        XCTAssertEqual(r.fraction, 0.4375, accuracy: 0.0001)
    }

    func test_ring_empty() {
        let r = Summary.ring(limits: [], used: [:])
        XCTAssertEqual(r.remaining, 0)
        XCTAssertEqual(r.total, 0)
        XCTAssertEqual(r.fraction, 0)
    }
}
