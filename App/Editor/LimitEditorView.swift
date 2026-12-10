import FamilyControls
import SwiftUI
import TimeLimitCore
import UIKit

/// B2 – Giới hạn mới / Sửa giới hạn.
struct LimitEditorView: View {
    @EnvironmentObject private var monitoring: MonitoringService
    @Environment(\.dismiss) private var dismiss
    @StateObject private var model: LimitEditorModel
    @State private var showPicker = false
    @State private var errorText: String?

    init(target: EditorTarget) {
        switch target {
        case .new: _model = StateObject(wrappedValue: LimitEditorModel(editing: nil))
        case .edit(let l): _model = StateObject(wrappedValue: LimitEditorModel(editing: l))
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    appsSection
                    if !model.rows.isEmpty { presets }
                    hideSwitch
                    repeatRow
                    Text("Thời gian tính lại từ 0 lúc nửa đêm.")
                        .font(.footnote)
                        .foregroundStyle(Theme.sub)
                        .frame(maxWidth: .infinity)
                    if let errorText {
                        Text(errorText).font(.footnote).foregroundStyle(Theme.warn)
                    }
                }
                .padding(20)
            }
            .background(Theme.card.ignoresSafeArea())
            .navigationTitle(model.isNew ? "Giới hạn mới" : "Sửa giới hạn")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Huỷ") { dismiss() }.foregroundStyle(Theme.sub)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: save) { Text("Lưu").fontWeight(.bold) }.foregroundStyle(Theme.accent)
                }
            }
        }
        .presentationDragIndicator(.visible)
        .familyActivityPicker(isPresented: $showPicker, selection: $model.selection)
        .onChange(of: model.selection) { _ in model.syncRowsWithSelection() }
        .onAppear {
            if model.isNew && model.rows.isEmpty { showPicker = true }
        }
    }

    private var appsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Mỗi app một giới hạn riêng").font(.subheadline).foregroundStyle(Theme.sub)
                Spacer()
                Button { showPicker = true } label: {
                    Label("Thêm app", systemImage: "plus").font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(Theme.accent)
            }
            if !model.rows.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(model.rows.enumerated()), id: \.element.id) { index, row in
                        rowView(row)
                        if index < model.rows.count - 1 {
                            Divider().background(Theme.button).padding(.leading, 14)
                        }
                    }
                }
                .background(Theme.sheetCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private func rowView(_ row: EditorRow) -> some View {
        HStack(spacing: 8) {
            Group {
                if let t = model.appToken(row) {
                    Label(t)
                } else if let t = model.categoryToken(row) {
                    Label(t)
                } else {
                    Text("App")
                }
            }
            .foregroundStyle(Theme.text)
            .lineLimit(1)
            Spacer(minLength: 4)
            stepButton("minus") { model.step(row.id, up: false) }
            Text(DurationFormat.short(row.minutes))
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .foregroundStyle(Theme.text)
                .frame(width: 72)
            stepButton("plus") { model.step(row.id, up: true) }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 60)
    }

    private func stepButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.text)
                .frame(width: 40, height: 40)
                .background(Theme.button, in: Circle())
        }
        .buttonStyle(.plain)
    }

    private var presets: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Đặt nhanh cho tất cả").font(.subheadline).foregroundStyle(Theme.sub)
            HStack(spacing: 8) {
                ForEach(EditorRules.presets, id: \.minutes) { p in
                    Button { model.applyPreset(p.minutes) } label: {
                        Text(p.label)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.text)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(Theme.button, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var hideSwitch: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle(isOn: $model.hideWhenDone) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ẩn app khi hết giờ").foregroundStyle(Theme.text)
                    Text("Tắt thì chỉ hiện màn chặn").font(.footnote).foregroundStyle(Theme.sub)
                }
            }
            .tint(Theme.accent)
            if model.hasCategory && model.hideWhenDone {
                Text("Nhóm app sẽ bị khoá thay vì ẩn.").font(.footnote).foregroundStyle(Theme.sub)
            }
        }
        .padding(14)
        .background(Theme.sheetCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var repeatRow: some View {
        HStack {
            Text("Áp dụng").foregroundStyle(Theme.text)
            Spacer()
            Text("Mỗi ngày").foregroundStyle(Theme.sub)
        }
        .padding(14)
        .background(Theme.sheetCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func save() {
        guard !model.rows.isEmpty else {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            showPicker = true
            return
        }
        let built = model.buildLimits()
        do {
            try monitoring.apply(built: built.limits, replacing: built.removedIDs)
            dismiss()
        } catch {
            errorText = "Không lưu được. Thử lại sau."
        }
    }
}
