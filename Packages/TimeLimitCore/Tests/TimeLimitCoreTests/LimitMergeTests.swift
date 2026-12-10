import XCTest
@testable import TimeLimitCore

final class LimitMergeTests: XCTestCase {
    private func make(_ byte: UInt8, _ m: Int = 60, id: UUID = UUID()) -> Limit {
        Limit(id: id, kind: .app, tokenData: Data([byte]), minutesPerDay: m, mode: .hide)
    }

    func test_merge_addsNewAfterExisting() {
        let a = make(1), b = make(2)
        let r = LimitMerge.merge(existing: [a], built: [b], replacing: [])
        XCTAssertEqual(r.limits, [a, b])
        XCTAssertEqual(r.removedIDs, [])
    }

    func test_merge_editKeepsPositionAndUnblocks() {
        let a = make(1), b = make(2)
        var a2 = a; a2.minutesPerDay = 90
        let r = LimitMerge.merge(existing: [a, b], built: [a2], replacing: [a.id])
        XCTAssertEqual(r.limits, [a2, b])
        XCTAssertEqual(r.removedIDs, [a.id])
    }

    func test_merge_editRemovedFromSelection_deletes() {
        let a = make(1), b = make(2)
        let r = LimitMerge.merge(existing: [a, b], built: [], replacing: [a.id])
        XCTAssertEqual(r.limits, [b])
        XCTAssertEqual(r.removedIDs, [a.id])
    }

    func test_merge_sameAppAgain_replacesOld() {
        let a = make(1, 60), dup = make(1, 30)
        let r = LimitMerge.merge(existing: [a], built: [dup], replacing: [])
        XCTAssertEqual(r.limits, [dup])
        XCTAssertEqual(r.removedIDs, [a.id])
    }
}
