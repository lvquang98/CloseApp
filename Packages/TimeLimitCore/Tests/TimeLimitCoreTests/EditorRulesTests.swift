import XCTest
@testable import TimeLimitCore

final class EditorRulesTests: XCTestCase {
    func test_step() {
        XCTAssertEqual(EditorRules.step(60, up: true), 75)
        XCTAssertEqual(EditorRules.step(60, up: false), 45)
        XCTAssertEqual(EditorRules.step(15, up: false), 15)
        XCTAssertEqual(EditorRules.step(480, up: true), 480)
    }

    func test_presets() {
        XCTAssertEqual(EditorRules.presets.map(\.minutes), [15, 30, 60, 120])
        XCTAssertEqual(EditorRules.presets.map(\.label), ["15p", "30p", "1 giờ", "2 giờ"])
    }
}
