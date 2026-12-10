# App Time Limit (iOS) — Thiết kế bản đầu tiên

Ngày: 2026-12-10 · Trạng thái: chờ duyệt
Thiết kế giao diện: mẫu B trên canvas https://claude.ai/artifact/FikTttAgsXPmve5x42GhpT (B1–B5)

## 1. Mục đích

App đơn giản để tự giới hạn thời gian dùng từng app trên iPhone mỗi ngày. Hết giờ thì app đó bị khoá (hiện màn chặn) hoặc bị ẩn hẳn khỏi màn hình chính tới 00:00. Tiêu chí: đơn giản, dễ dùng, trải nghiệm tốt. Làm iOS trước, Android sau.

## 2. Mục tiêu

- Đặt giới hạn phút/ngày **riêng cho từng app** (hoặc từng nhóm app của iOS, ví dụ "Mạng xã hội").
- Hết giờ: **khoá** (màn chặn) hoặc **ẩn** (app biến khỏi màn hình chính), chọn theo từng giới hạn.
- Thông báo trước lúc **còn 5 phút** và **còn 1 phút**.
- 00:00 đếm lại từ 0, mở lại mọi app.
- Màn chính: vòng tròn "còn lại hôm nay" + danh sách giới hạn và trạng thái.
- Hướng dẫn cấp quyền Screen Time lần đầu.
- Cài thử lên iPhone thật từ Xcode trước khi lên App Store.

## 3. Không làm ở bản này

- Xin thêm giờ (thêm 5 phút, mở tạm).
- Chặn sửa/xoá giới hạn giữa ngày, chặn xoá app quản lý, chặn bản web (Safari), chế độ phụ huynh.
- Báo cáo tuần (ẩn link "Báo cáo tuần" ở B1).
- Lịch theo ngày trong tuần (luôn "Mỗi ngày").
- Android, iPad, đồng bộ nhiều máy, tài khoản, server.
- Chế độ sáng (bản đầu chỉ giao diện tối như mẫu B).

## 4. Ràng buộc

- iOS 16.0 trở lên (cần `AuthorizationCenter.requestAuthorization(for: .individual)`).
- Cần máy Mac có Xcode, tài khoản Apple Developer trả phí, iPhone thật (API Screen Time không chạy đúng trên máy giả lập).
- Quyền Family Controls: bản phát triển dùng ngay để cài từ Xcode; bản phân phối (TestFlight/App Store) phải xin Apple duyệt — nộp đơn sớm.
- App không đọc được tên app dạng chữ: chỉ có token mờ, hiển thị tên + icon bằng `Label(token)` của Apple.
- Số phút đã dùng chỉ hiển thị được trong extension báo cáo (`DeviceActivityReport`), không đưa ra ngoài được.
- Mọi dữ liệu nằm trên máy.

## 5. Các cách làm đã cân nhắc

| Cách | Ưu | Nhược |
|---|---|---|
| **SwiftUI native + các extension Screen Time** (chọn) | API Screen Time chỉ có cho Swift, extension phải viết native; ít lớp trung gian | Không dùng chung code với Android |
| Flutter / React Native + module native | Dùng chung UI với Android sau này | Phần lõi (3 extension, token, picker) vẫn phải viết Swift; thêm cầu nối phức tạp, giao diện màn chặn/báo cáo vẫn là SwiftUI |
| Web app / PWA | Nhanh | Không truy cập được Screen Time, loại |

Chọn SwiftUI native vì gần như toàn bộ giá trị của app nằm trong API Screen Time.

## 6. Kiến trúc

Một app + 3 extension, chung một App Group (`group.<bundle>.shared`):

1. **App chính (SwiftUI)** — màn B4, B1, B2. Lưu danh sách giới hạn, gọi `DeviceActivityCenter.startMonitoring`.
2. **DeviceActivityMonitor extension** — nhận sự kiện:
   - `intervalDidStart` (00:00): xoá mọi khoá/ẩn.
   - `eventDidReachThreshold`: sự kiện cảnh báo → gửi thông báo cục bộ (B5); sự kiện hết giờ → khoá hoặc ẩn.
3. **ShieldConfiguration extension** — vẽ màn chặn B3 (icon, tiêu đề "Hết giờ <app> hôm nay", dòng "Bạn đã dùng đủ X. Hẹn gặp lại lúc 00:00.", một nút "Đóng").
4. **DeviceActivityReport extension** — vẽ vòng tròn và **cả danh sách giới hạn** ở B1, vì số phút đã dùng chỉ đọc được trong extension này. App chính nhúng nó bằng `DeviceActivityReport(context, filter:)`; extension đọc danh sách Limit từ App Group để biết giới hạn của từng dòng.
   - Vòng tròn = tổng phút còn lại / tổng phút giới hạn của mọi Limit.
   - Trạng thái "Hết giờ" / "Đã ẩn tới 00:00" lấy từ danh sách token đã khoá mà Monitor extension ghi vào App Group.

### Dữ liệu (JSON trong App Group)

```
Limit {
  id: UUID
  target: .app(ApplicationToken) | .category(ActivityCategoryToken)
  minutesPerDay: Int        // 15…480, bước 15
  mode: .lock | .hide
}
```

### Theo dõi

- Một `DeviceActivityName("daily")`, lịch 00:00–23:59, `repeats: true`.
- Mỗi Limit sinh tối đa 3 `DeviceActivityEvent` trên cùng token:
  - `limit-<id>` ngưỡng = minutesPerDay
  - `warn5-<id>` ngưỡng = minutesPerDay − 5 (chỉ khi minutesPerDay > 5)
  - `warn1-<id>` ngưỡng = minutesPerDay − 1
- Thêm, sửa hoặc xoá giới hạn: dừng và chạy lại monitoring với toàn bộ danh sách.

### Khi hết giờ

- `mode = .lock`: thêm token vào `ManagedSettingsStore().shield.applications` (hoặc `shield.applicationCategories`).
- `mode = .hide`: thêm `Application(token:)` vào `store.application.blockedApplications`. Nhóm app không ẩn được bằng cách này → với nhóm, `hide` lùi về `lock` và B2 ghi rõ.
- 00:00: `store.clearAllSettings()`.

## 7. Màn hình và hành vi

| Màn | Nội dung | Ghi chú |
|---|---|---|
| B4 Cấp quyền | Giải thích + 3 cam kết + "Tiếp tục" → hộp thoại iOS | Bị từ chối: ở lại B4, hiện dòng hướng dẫn mở Cài đặt và nút thử lại |
| B1 Hôm nay | Vòng tròn còn lại (từ Report extension), danh sách giới hạn với "còn Xp" / "Hết giờ" / "Đã ẩn tới 00:00", nút "Giới hạn mới" | Chạm một dòng → mở B2 ở chế độ sửa; vuốt để xoá |
| B2 Giới hạn mới | "+ Thêm app" mở `FamilyActivityPicker`; mỗi app đã chọn một dòng −/+; "Đặt nhanh cho tất cả"; công tắc "Ẩn app khi hết giờ"; Huỷ/Lưu | Giới hạn mới: bảng chọn app tự mở ngay. Mỗi dòng lưu thành một Limit riêng; công tắc áp cho mọi Limit của lần lưu đó |
| B3 Màn chặn | Do ShieldConfiguration vẽ, một nút "Đóng" | Chỉ hiện ở chế độ khoá |
| B5 Thông báo | "Còn 5 phút <app>" / "Còn 1 phút <app>" | Thông báo cục bộ; xin quyền thông báo ngay sau B4 |

Màu và chữ theo mẫu B: nền #0E0F11, thẻ #1A1C1F, chữ #F2F3F4 / #A0A6AD, nhấn #F5A524, cảnh báo #FF9B7A; font hệ thống (SF Pro) thay cho Be Vietnam Pro trong bản mockup.

## 7b. Luồng người dùng tối ưu

Mục tiêu: lần đầu có giới hạn đầu tiên trong khoảng 6 lần chạm; các lần sau 3–4 lần chạm.

**Lần đầu mở app**
1. B4 → "Tiếp tục" → hộp thoại Screen Time của iOS → "Tiếp tục".
2. Ngay sau đó hỏi quyền thông báo (một hộp thoại iOS).
3. **Không vào màn chính trống** mà mở thẳng B2 với bảng chọn app của Apple đã bật sẵn.
4. Chọn app → B2 hiện mỗi app một dòng, mặc định **1 giờ** → "Lưu" → B1.

**Thêm giới hạn sau này:** B1 "Giới hạn mới" → B2 mở kèm bảng chọn app → chọn → Lưu.
**Sửa:** chạm dòng ở B1 → B2 điền sẵn → −/+ → Lưu. **Xoá:** vuốt dòng ở B1.
**Ngày thường:** người dùng không cần mở app. Mọi việc (đếm giờ, cảnh báo, khoá/ẩn, mở lại lúc 00:00) tự chạy.

Mặc định: 1 giờ/app, công tắc "Ẩn app khi hết giờ" **bật** (đúng mong muốn ban đầu "hết giờ thì không tìm thấy app").

## 8. Tình huống đã tính

- Đang dùng app thì hết giờ: màn chặn phủ ngay (khoá) hoặc app bị đóng và ẩn (ẩn).
- Dùng xuyên nửa đêm: iOS tự chia theo khoảng 00:00–23:59.
- Tắt máy/khởi động lại: iOS tự giữ monitoring.
- Gỡ rồi cài lại app bị giới hạn: token có thể đổi → dòng đó hiện "Chọn lại app".
- Giới hạn hạ xuống dưới số phút đã dùng: ngưỡng coi như đã qua, khoá ngay (cần kiểm chứng, xem mục 9).

## 8b. Hiệu năng và pin

Nguyên tắc: **app không tự đếm giờ.** iOS vốn đã đếm thời gian dùng cho tính năng Thời gian sử dụng. App chỉ đăng ký ngưỡng rồi để iOS đánh thức đúng lúc, nên khi đóng app chi phí pin gần bằng 0.

**Không bao giờ làm**
- Không chạy nền liên tục, không timer, không kiểm tra định kỳ, không dùng mẹo giữ app sống (âm thanh nền, vị trí, VPN).
- Không mạng, không server, không SDK thống kê/quảng cáo, không thư viện bên thứ ba.
- Không đồng hồ đếm từng giây trên màn chính.

**Phần chạy nền chỉ thức khi có sự kiện**
- Mỗi ngày tối đa: 1 lần lúc 00:00 + 3 lần mỗi giới hạn (còn 5 phút, còn 1 phút, hết giờ). 5 giới hạn → tối đa 16 lần thức/ngày.
- Mỗi lần chỉ làm: đọc 1 file JSON nhỏ (dưới 10 KB) → ghi khoá/ẩn hoặc tạo 1 thông báo → thoát. Mục tiêu dưới 50 ms.
- Monitor extension bị iOS giới hạn khoảng 6 MB bộ nhớ: không import SwiftUI hay thư viện lớn, chỉ Foundation + ManagedSettings + UserNotifications.
- Màn chặn (ShieldConfiguration) chỉ trả về chữ và màu, tra 1 lần trong JSON đã đọc, không xử lý gì thêm.

**App chính**
- Chỉ gọi `startMonitoring` khi bấm Lưu hoặc xoá giới hạn, không gọi mỗi lần mở app.
- Màn B1 làm mới khi mở app hoặc quay lại app (`scenePhase` = active), không tự làm mới liên tục.
- Báo cáo (Report extension) chỉ chạy khi B1 đang hiện; bộ lọc chỉ lấy **hôm nay**, chia theo **ngày** (không theo giờ), chỉ các app/nhóm có giới hạn, không duyệt toàn bộ app trong máy.
- Danh sách giới hạn đọc 1 lần, giữ trong bộ nhớ; ghi file nguyên khối (atomic) khi Lưu.
- Khởi động app mục tiêu dưới 0,5 giây; dung lượng app dưới 10 MB.

**Đo đạc trước khi phát hành**
- Xcode Energy gauge khi đang mở B1: mức "Low".
- Instruments đo thời gian chạy của Monitor extension mỗi lần thức.
- Dùng thật 2 ngày, xem Cài đặt › Pin: app gần 0% hoạt động nền.

## 9. Cần kiểm chứng sớm trên máy thật

1. `blockedApplications` có thật sự ẩn app khỏi màn hình chính và hiện lại sau `clearAllSettings()`.
2. Khi chạy lại monitoring giữa ngày, sự kiện có ngưỡng đã vượt có bắn ngay không.
3. Thông báo cục bộ gửi được từ Monitor extension.

Nếu (1) không đạt: chế độ ẩn lùi về khoá, báo lại để quyết định.

## 10. Để người code tự quyết

Cấu trúc thư mục Xcode, tên bundle id, cách lưu JSON, cách test (unit test cho phần tính ngưỡng và lưu dữ liệu), chi tiết animation.

## 11. Còn mở

- Tên chính thức của app (đang tạm "Time Limit", thư mục `D:\Ai\App\AppTimeLimit`).
