# Prompt: App Time Limit (iOS)

Hãy xây dựng một app iOS tên tạm **Time Limit** giúp tôi tự giới hạn thời gian dùng từng app trên iPhone mỗi ngày.

## Mục tiêu
- Tiêu chí số 1: **đơn giản, dễ dùng, trải nghiệm tốt**.
- Đặt số phút mỗi ngày **riêng cho từng app** (hoặc từng nhóm app của iOS như "Mạng xã hội").
- Hết giờ: **ẩn hẳn app khỏi máy** (biến khỏi màn hình chính, như không tìm thấy) hoặc **khoá** (mở ra là gặp màn chặn). Chọn theo từng giới hạn; mặc định là ẩn.
- Thông báo trước khi hết giờ: **còn 5 phút** và **còn 1 phút**.
- **00:00** đếm lại từ 0, app bị ẩn/khoá tự hiện lại.
- Ngày thường không cần mở app, mọi thứ tự chạy.

## Không làm ở bản đầu
Xin thêm giờ, chặn sửa giới hạn giữa ngày, chống lách luật (web, xoá app), chế độ phụ huynh, báo cáo tuần, lịch theo ngày trong tuần, chế độ sáng, Android, tài khoản, server.

## Công nghệ và ràng buộc
- **SwiftUI native**, iOS 16+, chỉ iPhone.
- Dùng Screen Time API: **FamilyControls** (xin quyền `.individual`, `FamilyActivityPicker`), **DeviceActivity** (đếm ngưỡng), **ManagedSettings** (`shield` để khoá, `application.blockedApplications` để ẩn), **ManagedSettingsUI** (màn chặn), **DeviceActivityReport** (hiển thị số phút đã dùng).
- 1 app + 3 extension (Monitor, ShieldConfiguration, Report), dùng chung App Group.
- Logic thuần (model, lưu trữ, tính ngưỡng, chữ hiển thị) tách thành Swift package `TimeLimitCore` chỉ dùng Foundation, có unit test.
- Cần tài khoản **Apple Developer trả phí** (Family Controls không có với Apple ID miễn phí). Không có Mac: build trên cloud (Codemagic/GitHub Actions) với hồ sơ development, cài qua link.

## Hiệu năng và pin (bắt buộc)
- **App không tự đếm giờ**: iOS đếm, app chỉ đăng ký ngưỡng và được đánh thức đúng lúc.
- Không chạy nền liên tục, không timer, không mạng, không thư viện bên thứ ba, không SDK thống kê.
- Mỗi giới hạn 3 sự kiện/ngày (còn 5 phút, còn 1 phút, hết giờ) + 1 lần lúc 00:00. Mỗi lần thức: đọc 1 file JSON nhỏ → khoá/ẩn hoặc gửi 1 thông báo → thoát, dưới 50 ms; Monitor extension dưới 6 MB, không import SwiftUI.
- Màn chính chỉ làm mới khi mở app; báo cáo chỉ lấy dữ liệu hôm nay của các app có giới hạn.
- Mục tiêu: app gần 0% pin chạy nền trong Cài đặt › Pin.

## Luồng người dùng
1. **Lần đầu (khoảng 6 lần chạm):** màn cấp quyền → hộp thoại Screen Time → hộp thoại thông báo → mở thẳng bảng "Giới hạn mới" với bảng chọn app bật sẵn → chọn app (mặc định 1 giờ/app) → Lưu → màn chính.
2. **Thêm:** "Giới hạn mới" → bảng chọn app tự mở → chọn → Lưu.
3. **Sửa/xoá:** nút "Sửa" trên màn chính → danh sách giới hạn → chạm để sửa, vuốt để xoá. Sửa hoặc xoá một giới hạn đang bị ẩn/khoá thì app đó hiện lại ngay.

## Giao diện (mẫu B: tối, một vòng tròn)
Màu: nền `#0E0F11`, thẻ `#1A1C1F`, thẻ trong bảng `#23262A`, nút phụ `#33373C`, chữ `#F2F3F4`, chữ phụ `#A0A6AD`, nhấn cam `#F5A524` (chữ trên nền cam `#1A1200`), cảnh báo `#FF9B7A`. Font hệ thống.

- **B4 – Cấp quyền:** icon đồng hồ cam; tiêu đề "Cho phép theo dõi thời gian dùng app"; 3 cam kết: "Chỉ ở trên máy bạn", "Không đọc nội dung", "Tắt được bất cứ lúc nào"; nút "Tiếp tục". Bị từ chối thì hướng dẫn mở Cài đặt và nút "Thử lại".
- **B1 – Hôm nay:** tiêu đề lớn "Hôm nay", nút "Sửa"; vòng tròn lớn ghi "Còn lại / 1:45 / trên 4 giờ"; danh sách mỗi giới hạn một dòng (icon + tên app, bên phải "20p còn lại" hoặc "Đã ẩn tới 00:00" hoặc "Hết giờ"); nút cam "Giới hạn mới" ở dưới.
- **B2 – Giới hạn mới:** dạng bảng trượt lên, "Huỷ" / "Giới hạn mới" / "Lưu"; "+ Thêm app"; mỗi app một dòng với nút −/+ (bước 15 phút, từ 15 phút tới 8 giờ); "Đặt nhanh cho tất cả: 15p · 30p · 1 giờ · 2 giờ"; công tắc "Ẩn app khi hết giờ" (bật sẵn); "Áp dụng: Mỗi ngày"; chân trang "Thời gian tính lại từ 0 lúc nửa đêm."
- **B3 – Màn chặn (chế độ khoá):** nền tối, icon đồng hồ cam, "Hết giờ TikTok hôm nay", "Bạn đã dùng đủ 1 giờ. Hẹn gặp lại lúc 00:00.", một nút cam "Đóng".
- **B5 – Thông báo:** "Còn 5 phút TikTok" / "Hết 5 phút nữa TikTok sẽ ẩn tới 00:00." (không lấy được tên app thì: "Còn 5 phút" / "Một app bạn giới hạn sẽ ẩn sau 5 phút nữa.").

## Tình huống phải xử lý
- Đang dùng app thì hết giờ: khoá ngay hoặc đóng và ẩn app.
- Máy tắt lúc 00:00: lần mở app sau, nếu dữ liệu khoá là của hôm trước thì tự mở lại hết.
- File dữ liệu hỏng/thiếu: coi như chưa có giới hạn, không crash.
- Nhóm app không ẩn được: tự chuyển sang khoá và ghi rõ trong bảng "Giới hạn mới".
- Gỡ rồi cài lại app bị giới hạn: dòng đó hiện "Chọn lại app".

## Cách làm
- Kiểm chứng sớm nhất trên iPhone thật: `blockedApplications` có thật sự ẩn app và hiện lại sau khi xoá cài đặt không. Không được thì chế độ ẩn chuyển về khoá.
- Viết test trước cho phần lõi (TDD), commit nhỏ, không ghi Claude là đồng tác giả.
- Trả lời và viết chữ trong app bằng tiếng Việt.

## Tài liệu liên quan
- Thiết kế giao diện: https://claude.ai/artifact/FikTttAgsXPmve5x42GhpT (hàng mẫu B)
- Spec: `docs/superpowers/specs/2026-12-10-app-time-limit-ios-design.md`
- Kế hoạch: `docs/superpowers/plans/2026-12-10-app-time-limit-ios.md`
