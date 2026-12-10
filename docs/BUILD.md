# Build và cài app Time Limit

## Đã có, chạy được trên Windows
- Unit test phần lõi: `bash scripts/test-core.sh` (Docker, `swift:5.10`).

## Biên dịch kiểm tra miễn phí (không cần Mac, không cần tài khoản Apple)
1. Tạo repo trên GitHub (để riêng tư cũng được) và đẩy thư mục này lên.
2. Workflow `.github/workflows/ios-build.yml` tự chạy: test phần lõi trên Linux, sinh dự án bằng XcodeGen và build không ký trên `macos-latest`.
3. Xem kết quả ở tab **Actions** của repo. Lỗi biên dịch nằm trong bước "Build (không ký)".

Lưu ý: repo riêng tư có 2.000 phút Actions/tháng miễn phí, phút macOS tính gấp 10 (khoảng 200 phút macOS). Repo công khai thì không giới hạn.

## Cài lên iPhone (cần tài khoản Apple Developer 99 USD/năm)
Quyền Family Controls (Screen Time) không có với Apple ID miễn phí.
1. Đổi `DEVELOPMENT_TEAM` và các `PRODUCT_BUNDLE_IDENTIFIER` trong `project.yml`, App Group trong `project.yml` và `Shared/AppGroup.swift` cho khớp tài khoản.
2. Thêm UDID iPhone vào tài khoản, tạo App ID cho app + 4 extension, bật Family Controls và App Groups.
3. Kết nối repo với Codemagic, làm theo phần đầu `codemagic.yaml`, chạy workflow `ios-development`.
4. Tải `.ipa` từ Codemagic, cài qua link cài đặt của Codemagic, tin cậy ở Cài đặt › Cài đặt chung › Quản lý VPN & Thiết bị.

## Phải kiểm chứng trên máy thật (spec mục 9)
- `blockedApplications` có ẩn hẳn app và hiện lại sau `clearAllSettings` không.
- Gọi lại `startMonitoring` giữa ngày (khi sửa giới hạn): iOS có tính tiếp số phút đã dùng từ 00:00 không, và `intervalDidStart` có bị gọi lại (xoá trạng thái khoá) không.
- Nút "Đóng" trên màn chặn đóng app (ShieldAction extension trả `.close`).
- Token mã hoá JSON có ổn định giữa các lần (bảng sửa nhận đúng dòng cũ).
