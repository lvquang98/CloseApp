import Foundation

public enum LimitMerge {
    /// Gộp các giới hạn vừa tạo/sửa (`built`) vào danh sách hiện có.
    /// - `replacing`: id của giới hạn đang được sửa (sẽ được mở khoá).
    /// - Giới hạn cũ trùng app/nhóm với một dòng mới bị thay thế.
    /// Trả về danh sách mới và id cần mở khoá ngay.
    public static func merge(existing: [Limit], built: [Limit], replacing: Set<UUID>) -> (limits: [Limit], removedIDs: Set<UUID>) {
        var used = Set<UUID>()
        var removed = Set<UUID>()
        var result: [Limit] = []
        for old in existing {
            if let same = built.first(where: { $0.id == old.id }) {
                result.append(same)
                used.insert(same.id)
                removed.insert(old.id)
            } else if replacing.contains(old.id) || built.contains(where: { $0.kind == old.kind && $0.tokenData == old.tokenData }) {
                removed.insert(old.id)
            } else {
                result.append(old)
            }
        }
        result += built.filter { !used.contains($0.id) }
        return (result, removed)
    }
}
