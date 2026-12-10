import FamilyControls
import Foundation
import ManagedSettings
import TimeLimitCore

@MainActor
final class LimitEditorModel: ObservableObject {
    @Published var selection = FamilyActivitySelection()
    @Published var rows: [EditorRow] = []
    @Published var hideWhenDone = true

    let editing: Limit?

    init(editing: Limit?) {
        self.editing = editing
        guard let limit = editing else { return }
        rows = EditorRows.rows(from: limit)
        hideWhenDone = limit.mode == .hide
        var s = FamilyActivitySelection()
        switch limit.kind {
        case .app: if let t = TokenCodec.app(limit.tokenData) { s.applicationTokens = [t] }
        case .category: if let t = TokenCodec.category(limit.tokenData) { s.categoryTokens = [t] }
        }
        selection = s
    }

    var isNew: Bool { editing == nil }
    var hasCategory: Bool { rows.contains { $0.kind == .category } }

    /// Gọi sau khi picker đóng: thêm dòng mới (60 phút), giữ số phút dòng cũ, bỏ dòng không còn chọn.
    func syncRowsWithSelection() {
        // Giữ thứ tự: dòng đã có trước, dòng mới sau.
        let apps: [(kind: TargetKind, data: Data)] = selection.applicationTokens.map { (kind: TargetKind.app, data: TokenCodec.encode($0)) }
        let cats: [(kind: TargetKind, data: Data)] = selection.categoryTokens.map { (kind: TargetKind.category, data: TokenCodec.encode($0)) }
        var targets = apps + cats
        let order = Dictionary(uniqueKeysWithValues: rows.enumerated().map { ("\($0.element.kind.rawValue)|\($0.element.tokenData.base64EncodedString())", $0.offset) })
        targets.sort { a, b in
            let ia = order["\(a.kind.rawValue)|\(a.data.base64EncodedString())"] ?? Int.max
            let ib = order["\(b.kind.rawValue)|\(b.data.base64EncodedString())"] ?? Int.max
            return ia < ib
        }
        rows = EditorRows.sync(rows, with: targets)
    }

    func step(_ id: UUID, up: Bool) {
        guard let i = rows.firstIndex(where: { $0.id == id }) else { return }
        rows[i].minutes = EditorRules.step(rows[i].minutes, up: up)
    }

    func applyPreset(_ m: Int) {
        for i in rows.indices { rows[i].minutes = m }
    }

    func buildLimits() -> (limits: [Limit], removedIDs: Set<UUID>) {
        (EditorRows.build(rows, hide: hideWhenDone), editing.map { [$0.id] } ?? [])
    }

    func appToken(_ row: EditorRow) -> ApplicationToken? { row.kind == .app ? TokenCodec.app(row.tokenData) : nil }
    func categoryToken(_ row: EditorRow) -> ActivityCategoryToken? { row.kind == .category ? TokenCodec.category(row.tokenData) : nil }
}
