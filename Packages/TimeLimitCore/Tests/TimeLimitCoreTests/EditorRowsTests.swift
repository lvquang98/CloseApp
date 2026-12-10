import XCTest
@testable import TimeLimitCore

final class EditorRowsTests: XCTestCase {
    func test_sync_keepsMinutesOfExistingRows_newRowsDefault60() {
        let old = EditorRow(id: UUID(), kind: .app, tokenData: Data([1]), minutes: 30)
        let rows = EditorRows.sync([old], with: [(.app, Data([1])), (.category, Data([2]))])
        XCTAssertEqual(rows.count, 2)
        XCTAssertEqual(rows[0], old)
        XCTAssertEqual(rows[1].kind, .category)
        XCTAssertEqual(rows[1].minutes, 60)
    }

    func test_sync_dropsUnselected() {
        let old = EditorRow(id: UUID(), kind: .app, tokenData: Data([1]), minutes: 30)
        XCTAssertEqual(EditorRows.sync([old], with: []), [])
    }

    func test_build_modeFromSwitch() {
        let r = EditorRow(id: UUID(), kind: .app, tokenData: Data([1]), minutes: 45)
        XCTAssertEqual(EditorRows.build([r], hide: true), [Limit(id: r.id, kind: .app, tokenData: Data([1]), minutesPerDay: 45, mode: .hide)])
        XCTAssertEqual(EditorRows.build([r], hide: false).first?.mode, .lock)
    }

    func test_rows_fromLimit() {
        let l = Limit(id: UUID(), kind: .category, tokenData: Data([3]), minutesPerDay: 120, mode: .lock)
        XCTAssertEqual(EditorRows.rows(from: l), [EditorRow(id: l.id, kind: .category, tokenData: Data([3]), minutes: 120)])
    }
}
