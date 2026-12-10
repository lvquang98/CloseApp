import SwiftUI

/// B4 – Cấp quyền lần đầu.
struct OnboardingView: View {
    @EnvironmentObject private var auth: AuthorizationService
    @State private var working = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 24)
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.accent.opacity(0.15))
                Image(systemName: "timer").font(.system(size: 36, weight: .semibold)).foregroundStyle(Theme.accent)
            }
            .frame(width: 80, height: 80)

            Text("Cho phép theo dõi thời gian dùng app")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Theme.text)
                .padding(.top, 28)
            Text("Cần quyền Thời gian sử dụng của iOS để đếm phút và ẩn app khi hết giờ.")
                .font(.body)
                .foregroundStyle(Theme.sub)
                .padding(.top, 10)

            VStack(alignment: .leading, spacing: 20) {
                promise("lock.shield", "Chỉ ở trên máy bạn", "Số liệu không gửi đi đâu cả.")
                promise("eye.slash", "Không đọc nội dung", "Chỉ biết bạn dùng app bao lâu.")
                promise("switch.2", "Tắt được bất cứ lúc nào", "Trong Cài đặt › Thời gian sử dụng.")
            }
            .padding(.top, 32)

            Spacer()

            if auth.denied {
                Text("Bạn chưa cho phép. Mở Cài đặt › Thời gian sử dụng để bật lại.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.warn)
                    .padding(.bottom, 12)
            }

            Button(action: start) {
                Text(auth.denied ? "Thử lại" : "Tiếp tục")
                    .font(.headline)
                    .foregroundStyle(Theme.onAccent)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Theme.accent, in: Capsule())
            }
            .disabled(working)

            Text("iOS sẽ hỏi bạn xác nhận ở bước sau.")
                .font(.footnote)
                .foregroundStyle(Theme.sub)
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 16)
        .background(Theme.bg.ignoresSafeArea())
    }

    private func promise(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(Theme.text)
                Text(detail).font(.subheadline).foregroundStyle(Theme.sub)
            }
        }
    }

    private func start() {
        working = true
        Task {
            if await auth.requestScreenTime() {
                await auth.requestNotifications()
            }
            working = false
        }
    }
}
