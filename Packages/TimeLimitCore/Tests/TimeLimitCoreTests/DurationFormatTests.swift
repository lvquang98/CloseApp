import XCTest
@testable import TimeLimitCore

final class DurationFormatTests: XCTestCase {
    func test_long() {
        XCTAssertEqual(DurationFormat.long(45), "45 phút")
        XCTAssertEqual(DurationFormat.long(60), "1 giờ")
        XCTAssertEqual(DurationFormat.long(75), "1 giờ 15 phút")
    }

    func test_short() {
        XCTAssertEqual(DurationFormat.short(30), "30 phút")
        XCTAssertEqual(DurationFormat.short(120), "2 giờ")
        XCTAssertEqual(DurationFormat.short(75), "1g 15p")
    }

    func test_clock() {
        XCTAssertEqual(DurationFormat.clock(105), "1:45")
        XCTAssertEqual(DurationFormat.clock(5), "0:05")
    }
}
