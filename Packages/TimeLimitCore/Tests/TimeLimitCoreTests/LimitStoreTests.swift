import XCTest
@testable import TimeLimitCore

final class LimitStoreTests: XCTestCase {
    var tmp: URL!

    override func setUpWithError() throws {
        tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tmp)
    }

    func test_store_roundTrip() throws {
        let a = Limit(id: UUID(), kind: .app, tokenData: Data([1, 2]), minutesPerDay: 60, mode: .hide)
        let b = Limit(id: UUID(), kind: .category, tokenData: Data([3]), minutesPerDay: 30, mode: .lock)
        let store = LimitStore(directory: tmp)
        try store.save([a, b])
        XCTAssertEqual(store.load(), [a, b])
    }

    func test_store_missingFile_returnsEmpty() {
        XCTAssertEqual(LimitStore(directory: tmp).load(), [])
    }

    func test_store_corruptFile_returnsEmpty() throws {
        try Data("not json".utf8).write(to: tmp.appendingPathComponent("limits.json"))
        XCTAssertEqual(LimitStore(directory: tmp).load(), [])
    }
}
