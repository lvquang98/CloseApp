import Foundation
import FamilyControls
import ManagedSettings

/// Đổi token ẩn danh của iOS sang Data để lưu trong limits.json.
enum TokenCodec {
    static func encode(_ t: ApplicationToken) -> Data { (try? JSONEncoder().encode(t)) ?? Data() }
    static func encode(_ t: ActivityCategoryToken) -> Data { (try? JSONEncoder().encode(t)) ?? Data() }
    static func app(_ d: Data) -> ApplicationToken? { try? JSONDecoder().decode(ApplicationToken.self, from: d) }
    static func category(_ d: Data) -> ActivityCategoryToken? { try? JSONDecoder().decode(ActivityCategoryToken.self, from: d) }
}
