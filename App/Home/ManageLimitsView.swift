import FamilyControls
import SwiftUI
import TimeLimitCore

/// Danh sách giới hạn để sửa (chạm) hoặc xoá (vuốt).
struct ManageLimitsView: View {
    @EnvironmentObject private var monitoring: MonitoringService
    @Environment(\.dismiss) private var dismiss
    let onEdit: (Limit) -> Void

    var body: some View {
        NavigationStack {
            List {
                ForEach(monitoring.limits) { limit in
                    Button { onEdit(limit) } label: {
                        HStack(spacing: 12) {
                            label(limit)
                            Spacer(minLength: 8)
                            if limit.effectiveMode == .hide {
                                Image(systemName: "eye.slash").foregroundStyle(Theme.sub)
                            }
                            Text(DurationFormat.short(limit.minutesPerDay))
                                .foregroundStyle(Theme.sub)
                                .monospacedDigit()
                        }
                    }
                    .listRowBackground(Theme.card)
                    .swipeActions {
                        Button(role: .destructive) {
                            try? monitoring.delete(limit.id)
                        } label: {
                            Text("Xoá")
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Giới hạn")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") { dismiss() }.foregroundStyle(Theme.accent)
                }
            }
            .overlay {
                if monitoring.limits.isEmpty {
                    Text("Chưa có giới hạn nào").foregroundStyle(Theme.sub)
                }
            }
        }
        .presentationDragIndicator(.visible)
    }

    @ViewBuilder
    private func label(_ limit: Limit) -> some View {
        if limit.kind == .app, let t = TokenCodec.app(limit.tokenData) {
            Label(t).foregroundStyle(Theme.text)
        } else if limit.kind == .category, let t = TokenCodec.category(limit.tokenData) {
            Label(t).foregroundStyle(Theme.text)
        } else {
            Text("Chọn lại app").foregroundStyle(Theme.accent)
        }
    }
}
