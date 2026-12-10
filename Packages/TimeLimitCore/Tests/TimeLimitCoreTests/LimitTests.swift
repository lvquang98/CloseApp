import XCTest
@testable import TimeLimitCore

final class LimitTests: XCTestCase {
    func test_categoryWithHide_isEffectivelyLock() {
        let l = Limit(id: UUID(), kind: .category, tokenData: Data([1]), minutesPerDay: 60, mode: .hide)
        XCTAssertEqual(l.effectiveMode, .lock)
    }

    func test_appWithHide_staysHide() {
        let l = Limit(id: UUID(), kind: .app, tokenData: Data([1]), minutesPerDay: 60, mode: .hide)
        XCTAssertEqual(l.effectiveMode, .hide)
    }

    func test_clamp() {
        XCTAssertEqual(LimitRules.clamp(0), 15)
        XCTAssertEqual(LimitRules.clamp(500), 480)
        XCTAssertEqual(LimitRules.clamp(74), 60)
        XCTAssertEqual(LimitRules.clamp(75), 75)
    }
}
