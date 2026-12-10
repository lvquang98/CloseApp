import Foundation

/// Đọc/ghi danh sách giới hạn ở `limits.json` trong thư mục chung (App Group).
public struct LimitStore {
    public let fileURL: URL

    public init(directory: URL) {
        fileURL = directory.appendingPathComponent("limits.json")
    }

    /// Thiếu file hoặc file hỏng thì coi như chưa có giới hạn nào (không crash extension).
    public func load() -> [Limit] {
        guard let data = try? Data(contentsOf: fileURL),
              let limits = try? JSONDecoder().decode([Limit].self, from: data) else {
            return []
        }
        return limits
    }

    public func save(_ limits: [Limit]) throws {
        let data = try JSONEncoder().encode(limits)
        try data.write(to: fileURL, options: .atomic)
    }
}
