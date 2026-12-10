import FamilyControls
import SwiftUI
import TimeLimitCore

/// Vòng tròn "Còn lại" + danh sách giới hạn (B1). Chạy trong tiến trình của Report extension.
struct TodayReportView: View {
    let config: TodayConfiguration

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                ring
                if !config.rows.isEmpty { list }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .background(Theme.bg)
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(Theme.ringTrack, lineWidth: 18)
            Circle()
                .trim(from: 0, to: config.fraction)
                .stroke(Theme.accent, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 4) {
                Text("Còn lại").font(.subheadline).foregroundStyle(Theme.sub)
                Text(DurationFormat.clock(config.remaining))
                    .font(.system(size: 40, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.text)
                Text("trên \(DurationFormat.long(config.total))").font(.subheadline).foregroundStyle(Theme.sub)
            }
        }
        .frame(width: 236, height: 236)
        .padding(.top, 8)
    }

    private var list: some View {
        VStack(spacing: 0) {
            ForEach(Array(config.rows.enumerated()), id: \.element.id) { index, row in
                HStack(spacing: 12) {
                    label(row)
                    Spacer(minLength: 8)
                    trailing(row.status)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 56)
                if index < config.rows.count - 1 {
                    Divider().background(Theme.button).padding(.leading, 16)
                }
            }
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    @ViewBuilder
    private func label(_ row: TodayRow) -> some View {
        if let t = row.appToken {
            Label(t).labelStyle(.titleAndIcon).foregroundStyle(Theme.text).lineLimit(1)
        } else if let t = row.categoryToken {
            Label(t).labelStyle(.titleAndIcon).foregroundStyle(Theme.text).lineLimit(1)
        } else {
            Text("App không còn trên máy").foregroundStyle(Theme.sub)
        }
    }

    @ViewBuilder
    private func trailing(_ status: LimitStatus) -> some View {
        switch status {
        case .remaining(let m):
            Text("\(DurationFormat.short(m)) còn lại")
                .foregroundStyle(m <= 20 ? Theme.accent : Theme.sub)
                .monospacedDigit()
        case .hidden:
            Text("Đã ẩn tới 00:00").foregroundStyle(Theme.sub)
        case .locked:
            Text("Hết giờ").foregroundStyle(Theme.warn)
        case .needsRepick:
            Text("Chọn lại app").foregroundStyle(Theme.accent)
        }
    }
}
