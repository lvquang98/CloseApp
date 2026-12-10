# App Time Limit (iOS) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** App iOS đặt giới hạn phút/ngày cho từng app; hết giờ thì khoá (màn chặn) hoặc ẩn app tới 00:00, có thông báo còn 5 phút và còn 1 phút.

**Architecture:** Logic thuần (model, lưu trữ, tính ngưỡng, chữ hiển thị) nằm trong Swift package `TimeLimitCore`, chỉ dùng Foundation, có unit test. App SwiftUI và 3 extension (DeviceActivityMonitor, ShieldConfiguration, DeviceActivityReport) dùng chung package này và thư mục `Shared/` (phần cần framework Screen Time), trao đổi dữ liệu qua App Group. iOS tự đếm giờ; app chỉ đăng ký ngưỡng, không chạy nền.

**Tech Stack:** Swift 5.9+, SwiftUI, FamilyControls, DeviceActivity, ManagedSettings, ManagedSettingsUI, UserNotifications, XCTest, XcodeGen (tạo `.xcodeproj` từ `project.yml`), Xcode 15+.

**Spec:** `docs/superpowers/specs/2026-12-10-app-time-limit-ios-design.md`

## Global Constraints

- iOS deployment target 16.0; chỉ iPhone; chỉ giao diện tối.
- Không mạng, không server, không thư viện bên thứ ba, không SDK thống kê/quảng cáo.
- Không timer, không chạy nền liên tục; chỉ phản ứng theo sự kiện DeviceActivity và `scenePhase`.
- Monitor extension chỉ import Foundation, DeviceActivity, ManagedSettings, FamilyControls, UserNotifications, TimeLimitCore (giới hạn bộ nhớ ~6 MB). Không SwiftUI.
- Giới hạn phút: tối thiểu 15, tối đa 480, bước 15, mặc định 60.
- Mặc định công tắc "Ẩn app khi hết giờ" = bật.
- Màu: nền `#0E0F11`, thẻ `#1A1C1F`, thẻ trong bảng `#23262A`, nút phụ `#33373C`, chữ `#F2F3F4`, chữ phụ `#A0A6AD`, nhấn `#F5A524`, chữ trên nền nhấn `#1A1200`, cảnh báo `#FF9B7A`. Font hệ thống.
- Một ManagedSettingsStore có tên `timelimit`. Một DeviceActivityName `daily`, lịch 00:00–23:59, `repeats: true`.
- App Group: `group.com.apptimelimit.shared`; bundle id gốc `com.apptimelimit.ios` (người dùng đổi trong `project.yml` theo tài khoản Apple của họ, mọi chỗ khác đọc từ hằng số).
- Mọi chữ hiển thị bằng tiếng Việt, đúng như các bước dưới ghi.
- Mọi struct public trong `TimeLimitCore` có `public init` đủ tham số (app và extension không dùng được memberwise init ngầm định).
- Commit message không có dòng Co-Authored-By.
- Task 1–3 chạy được bằng `swift test` ở bất kỳ máy có Swift; Task 4 trở đi cần Mac + Xcode + iPhone thật + tài khoản Apple Developer trả phí.

## Review Focus

1. **Monitor extension không lấy được tên app** (token ẩn danh) → thông báo vẫn phải có câu hợp lý, không có "nil" hay chỗ trống. Test ở Task 3 (`NotificationCopy` với `appName: nil`).
2. **Máy tắt lúc 00:00 hoặc extension không được gọi** → sáng hôm sau app vẫn bị ẩn. Người dùng mong app tự hiện lại. Test ở Task 2 (`BlockedState.isStale`) và xử lý ở Task 10.
3. **File `limits.json` hỏng hoặc thiếu** → extension không được crash, coi như không có giới hạn. Test ở Task 1.
4. **Giới hạn theo nhóm app mà bật "Ẩn"** → iOS không ẩn được nhóm, phải khoá thay vì im lặng không làm gì. Test ở Task 1 (`effectiveMode`).
5. **Sửa hoặc xoá một giới hạn đang bị khoá/ẩn** → app đó phải hiện lại ngay, không đợi tới 00:00. Test ở Task 2 (`BlockedState.removing`) và xử lý ở Task 6.

---

## Cấu trúc file

```
AppTimeLimit/
  project.yml                         XcodeGen: 1 app + 3 extension, entitlements, App Group
  Packages/TimeLimitCore/
    Package.swift
    Sources/TimeLimitCore/
      Limit.swift                     Limit, LimitMode, TargetKind, LimitRules
      LimitStore.swift                đọc/ghi limits.json
      BlockedState.swift              danh sách giới hạn đang bị khoá/ẩn + ngày
      EventPlanner.swift              tên sự kiện, ngưỡng, parse tên
      DurationFormat.swift            "1 giờ 15 phút", "1g 15p", "1:45"
      Summary.swift                   vòng tròn còn lại, trạng thái từng dòng
      Copy.swift                      chữ thông báo và màn chặn
    Tests/TimeLimitCoreTests/         1 file test cho mỗi file nguồn
  Shared/                             biên dịch vào app + extension cần
    AppGroup.swift                    hằng số group id, URL thư mục chung
    Theme.swift                       màu (chỉ app + Report)
    TokenCodec.swift                  Data <-> ApplicationToken / ActivityCategoryToken
    Enforcer.swift                    khoá/ẩn/mở qua ManagedSettingsStore("timelimit")
  App/
    TimeLimitApp.swift                điểm vào, chọn Onboarding hay Home
    Services/AuthorizationService.swift
    Services/MonitoringService.swift
    Onboarding/OnboardingView.swift   B4
    Home/HomeView.swift               B1 (nhúng Report)
    Home/ManageLimitsView.swift       danh sách để sửa/xoá
    Editor/LimitEditorModel.swift
    Editor/LimitEditorView.swift      B2
  MonitorExtension/DeviceActivityMonitorExtension.swift
  ShieldConfigExtension/ShieldConfigurationExtension.swift
  ReportExtension/
    TimeLimitReport.swift             @main DeviceActivityReportExtension
    TodayReportScene.swift
    TodayReportView.swift             vòng tròn + danh sách (B1)
```

**Lệch so với spec, cần báo người dùng:** view của Report extension chạy ở tiến trình riêng nên chạm vào dòng bên trong nó không gọi được app chính. Vì vậy B1 có nút "Sửa" ở góc trên, mở `ManageLimitsView` (chạm để sửa, vuốt để xoá), thay cho "chạm dòng ở B1".

---

### Task 1: Model và lưu trữ giới hạn

**Files:**
- Create: `Packages/TimeLimitCore/Package.swift`, `Sources/TimeLimitCore/Limit.swift`, `Sources/TimeLimitCore/LimitStore.swift`
- Test: `Tests/TimeLimitCoreTests/LimitTests.swift`, `Tests/TimeLimitCoreTests/LimitStoreTests.swift`

**Interfaces:**
- Produces:
  - `public enum LimitMode: String, Codable { case lock, hide }`
  - `public enum TargetKind: String, Codable { case app, category }`
  - `public struct Limit: Codable, Identifiable, Equatable { id: UUID; kind: TargetKind; tokenData: Data; minutesPerDay: Int; mode: LimitMode; var effectiveMode: LimitMode }`
  - `public enum LimitRules { static let minMinutes = 15, maxMinutes = 480, step = 15, defaultMinutes = 60; static func clamp(_ m: Int) -> Int }` (làm tròn xuống bội số 15 rồi kẹp trong [15, 480])
  - `public struct LimitStore { init(directory: URL); func load() -> [Limit]; func save(_ limits: [Limit]) throws }`, file `limits.json`, ghi `.atomic`

- [ ] **Step 1: Khởi tạo repo và package**

Run: `cd D:\Ai\App\AppTimeLimit && git init` rồi tạo `Package.swift` (swift-tools-version 5.9, platforms `.iOS(.v16), .macOS(.v13)`, library `TimeLimitCore`, test target `TimeLimitCoreTests`).

- [ ] **Step 2: Viết test hỏng**

```swift
func test_categoryWithHide_isEffectivelyLock() {
    let l = Limit(id: UUID(), kind: .category, tokenData: Data([1]), minutesPerDay: 60, mode: .hide)
    XCTAssertEqual(l.effectiveMode, .lock)
}
func test_appWithHide_staysHide() { /* kind .app, mode .hide → .hide */ }
func test_clamp() {
    XCTAssertEqual(LimitRules.clamp(0), 15); XCTAssertEqual(LimitRules.clamp(500), 480)
    XCTAssertEqual(LimitRules.clamp(74), 60); XCTAssertEqual(LimitRules.clamp(75), 75)
}
func test_store_roundTrip() { /* save 2 limit vào thư mục tạm, load() trả đúng 2 limit, đúng thứ tự */ }
func test_store_missingFile_returnsEmpty() { XCTAssertEqual(LimitStore(directory: tmp).load(), []) }
func test_store_corruptFile_returnsEmpty() { /* ghi "not json" vào limits.json → load() == [] */ }
```

- [ ] **Step 3: Chạy test, thấy hỏng**

Run: `swift test --package-path Packages/TimeLimitCore`
Expected: FAIL, lỗi biên dịch "cannot find 'Limit' in scope".

- [ ] **Step 4: Cài đặt `Limit.swift`, `LimitStore.swift`**

`load()` bắt mọi lỗi (thiếu file, JSON hỏng) và trả `[]`; không `throw`.

- [ ] **Step 5: Chạy test, thấy qua**

Run: `swift test --package-path Packages/TimeLimitCore` · Expected: tất cả PASS.

- [ ] **Step 6: Commit** `git add -A && git commit -m "feat(core): Limit model và LimitStore"`

---

### Task 2: Kế hoạch sự kiện và trạng thái bị khoá

**Files:**
- Create: `Sources/TimeLimitCore/EventPlanner.swift`, `Sources/TimeLimitCore/BlockedState.swift`
- Test: `Tests/TimeLimitCoreTests/EventPlannerTests.swift`, `Tests/TimeLimitCoreTests/BlockedStateTests.swift`

**Interfaces:**
- Consumes: `Limit`, `LimitStore` (Task 1)
- Produces:
  - `public enum EventKind: String { case warn5, warn1, limit }`
  - `public struct PlannedEvent: Equatable { name: String; limitID: UUID; kind: EventKind; thresholdMinutes: Int }`
  - `public enum EventPlanner { static func events(for limits: [Limit]) -> [PlannedEvent]; static func parse(_ eventName: String) -> (kind: EventKind, limitID: UUID)? }`
  - Tên sự kiện: `"<kind>-<uuidString>"`, ví dụ `limit-<uuid>`, `warn5-<uuid>`, `warn1-<uuid>`
  - `public struct BlockedState: Codable, Equatable { day: String; limitIDs: Set<UUID>; static func today(_ now: Date, calendar: Calendar) -> String; func isStale(now: Date, calendar: Calendar) -> Bool; func adding(_ id: UUID, now: Date, calendar: Calendar) -> BlockedState; func removing(_ ids: Set<UUID>) -> BlockedState }` (`day` dạng `yyyy-MM-dd` theo lịch máy)
  - `public struct BlockedStateStore { init(directory: URL); func load() -> BlockedState; func save(_ s: BlockedState) throws }`, file `blocked.json`, thiếu/hỏng → `BlockedState(day: "", limitIDs: [])`

- [ ] **Step 1: Viết test hỏng**

```swift
func test_events_threePerLimit() {
    let l = limit(minutes: 60)
    let e = EventPlanner.events(for: [l])
    XCTAssertEqual(e.map(\.kind), [.warn5, .warn1, .limit])
    XCTAssertEqual(e.map(\.thresholdMinutes), [55, 59, 60])
    XCTAssertEqual(e[2].name, "limit-\(l.id.uuidString)")
}
func test_events_minimum15_stillHasWarnings() { /* 15 → [10, 14, 15] */ }
func test_parse_roundTrip() { /* parse(e.name) == (e.kind, e.limitID) cho cả 3 */ }
func test_parse_garbage_returnsNil() { XCTAssertNil(EventPlanner.parse("abc")); XCTAssertNil(EventPlanner.parse("limit-notauuid")) }
func test_blocked_staleNextDay() {
    let s = BlockedState(day: "2026-12-10", limitIDs: [id])
    XCTAssertTrue(s.isStale(now: date("2026-12-11 07:00"), calendar: cal))
    XCTAssertFalse(s.isStale(now: date("2026-12-10 23:59"), calendar: cal))
}
func test_blocked_addingOnNewDay_resetsOld() { /* state ngày 10 có A; adding(B) ngày 11 → limitIDs == [B], day == "2026-12-11" */ }
func test_blocked_removing() { /* [A,B].removing([A]) == [B] */ }
func test_blockedStore_corrupt_returnsEmpty() { }
```

- [ ] **Step 2: Chạy test, thấy hỏng** · Run: `swift test --package-path Packages/TimeLimitCore` · Expected: FAIL (thiếu `EventPlanner`).
- [ ] **Step 3: Cài đặt** hai file trên. `events` chỉ thêm `warn5` khi `minutesPerDay > 5`, `warn1` khi `> 1`. Thứ tự: theo thứ tự limit, trong mỗi limit `warn5, warn1, limit`.
- [ ] **Step 4: Chạy test, thấy qua** · Expected: PASS.
- [ ] **Step 5: Commit** `git commit -am "feat(core): EventPlanner và BlockedState"`

---

### Task 3: Chữ hiển thị và tính toán màn chính

**Files:**
- Create: `Sources/TimeLimitCore/DurationFormat.swift`, `Summary.swift`, `Copy.swift`
- Test: `Tests/TimeLimitCoreTests/DurationFormatTests.swift`, `SummaryTests.swift`, `CopyTests.swift`

**Interfaces:**
- Consumes: `Limit`, `LimitMode`, `EventKind`
- Produces:
  - `public enum DurationFormat { static func long(_ m: Int) -> String; static func short(_ m: Int) -> String; static func clock(_ m: Int) -> String }`
  - `public enum LimitStatus: Equatable { case remaining(Int), locked, hidden, needsRepick }`
  - `public enum Summary { static func status(limit: Limit, usedMinutes: Int?, isBlocked: Bool, tokenValid: Bool) -> LimitStatus; static func ring(limits: [Limit], used: [UUID: Int]) -> (remaining: Int, total: Int, fraction: Double) }`
  - `public enum NotificationCopy { static func make(kind: EventKind, appName: String?, mode: LimitMode) -> (title: String, body: String) }`
  - `public enum ShieldCopy { static func make(appName: String?, minutesPerDay: Int?) -> (title: String, subtitle: String, button: String) }`

- [ ] **Step 1: Viết test hỏng**

```swift
func test_long() { XCTAssertEqual(DurationFormat.long(45), "45 phút"); XCTAssertEqual(DurationFormat.long(60), "1 giờ"); XCTAssertEqual(DurationFormat.long(75), "1 giờ 15 phút") }
func test_short() { XCTAssertEqual(DurationFormat.short(30), "30 phút"); XCTAssertEqual(DurationFormat.short(120), "2 giờ"); XCTAssertEqual(DurationFormat.short(75), "1g 15p") }
func test_clock() { XCTAssertEqual(DurationFormat.clock(105), "1:45"); XCTAssertEqual(DurationFormat.clock(5), "0:05") }
func test_status() {
    XCTAssertEqual(Summary.status(limit: l60hide, usedMinutes: 40, isBlocked: false, tokenValid: true), .remaining(20))
    XCTAssertEqual(Summary.status(limit: l60hide, usedMinutes: 60, isBlocked: true, tokenValid: true), .hidden)
    XCTAssertEqual(Summary.status(limit: cat60hide, usedMinutes: 60, isBlocked: true, tokenValid: true), .locked)
    XCTAssertEqual(Summary.status(limit: l60hide, usedMinutes: nil, isBlocked: false, tokenValid: false), .needsRepick)
    XCTAssertEqual(Summary.status(limit: l60hide, usedMinutes: nil, isBlocked: false, tokenValid: true), .remaining(60))
}
func test_ring() { /* limits 60+120+60, used 60,40,35 → remaining 0+80+25=105, total 240, fraction 0.4375; used vượt giới hạn không làm âm */ }
func test_ring_empty() { /* [] → (0, 0, 0) không chia cho 0 */ }
func test_notification_withName() {
    XCTAssertEqual(NotificationCopy.make(kind: .warn5, appName: "TikTok", mode: .hide).title, "Còn 5 phút TikTok")
    XCTAssertEqual(NotificationCopy.make(kind: .warn5, appName: "TikTok", mode: .hide).body, "Hết 5 phút nữa TikTok sẽ ẩn tới 00:00.")
    XCTAssertEqual(NotificationCopy.make(kind: .warn1, appName: "TikTok", mode: .lock).body, "Hết 1 phút nữa TikTok sẽ bị khoá tới 00:00.")
}
func test_notification_noName() {
    let c = NotificationCopy.make(kind: .warn5, appName: nil, mode: .hide)
    XCTAssertEqual(c.title, "Còn 5 phút"); XCTAssertEqual(c.body, "Một app bạn giới hạn sẽ ẩn sau 5 phút nữa.")
}
func test_shield() {
    let s = ShieldCopy.make(appName: "TikTok", minutesPerDay: 60)
    XCTAssertEqual(s.title, "Hết giờ TikTok hôm nay")
    XCTAssertEqual(s.subtitle, "Bạn đã dùng đủ 1 giờ.\nHẹn gặp lại lúc 00:00.")
    XCTAssertEqual(s.button, "Đóng")
    XCTAssertEqual(ShieldCopy.make(appName: nil, minutesPerDay: nil).title, "Hết giờ hôm nay")
    XCTAssertEqual(ShieldCopy.make(appName: nil, minutesPerDay: nil).subtitle, "Hẹn gặp lại lúc 00:00.")
}
```

- [ ] **Step 2: Chạy test, thấy hỏng** · Expected: FAIL.
- [ ] **Step 3: Cài đặt** ba file. `status`: `!tokenValid` → `.needsRepick`; `isBlocked` → `.hidden` nếu `effectiveMode == .hide`, ngược lại `.locked`; còn lại `.remaining(max(0, minutesPerDay - (used ?? 0)))`. `kind == .limit` trong `NotificationCopy` không dùng (gọi sai thì trả chuỗi rỗng).
- [ ] **Step 4: Chạy test, thấy qua** · Expected: PASS.
- [ ] **Step 5: Commit** `git commit -am "feat(core): định dạng thời gian, trạng thái, chữ thông báo và màn chặn"`

---

### Task 4: Dự án Xcode và kiểm chứng ẩn/khoá trên máy thật

Đây là bước kiểm chứng sớm theo spec mục 9. Cần Mac.

**Files:**
- Create: `project.yml`, `Shared/AppGroup.swift`, `Shared/TokenCodec.swift`, `Shared/Enforcer.swift`, `App/TimeLimitApp.swift` (tạm: màn spike), các file `Info.plist` / `.entitlements` do XcodeGen sinh
- Create rỗng: `MonitorExtension/DeviceActivityMonitorExtension.swift`, `ShieldConfigExtension/ShieldConfigurationExtension.swift`, `ReportExtension/TimeLimitReport.swift`

**Interfaces:**
- Consumes: `Limit`, `LimitMode`, `TargetKind` (Task 1)
- Produces:
  - `enum AppGroup { static let id = "group.com.apptimelimit.shared"; static var directory: URL }`
  - `enum TokenCodec { static func encode(_ t: ApplicationToken) -> Data; static func encode(_ t: ActivityCategoryToken) -> Data; static func app(_ d: Data) -> ApplicationToken?; static func category(_ d: Data) -> ActivityCategoryToken? }` (JSONEncoder/Decoder)
  - `struct Enforcer { static let store = ManagedSettingsStore(named: .init("timelimit")); static func block(_ l: Limit); static func unblock(_ ls: [Limit]); static func clearAll() }`
    - `block`: `.hide` + `.app` → thêm `Application(token:)` vào `store.application.blockedApplications`; còn lại → thêm vào `store.shield.applications` hoặc `store.shield.applicationCategories = .specific(...)`
- Targets trong `project.yml`: `TimeLimit` (app), `TimeLimitMonitor` (`com.apple.deviceactivity.monitor-extension`), `TimeLimitShield` (`com.apple.ManagedSettingsUI.shield-configuration-service`), `TimeLimitReport` (`com.apple.deviceactivityui.report-extension`). Cả 4 có entitlement `com.apple.developer.family-controls` và App Group. Package `TimeLimitCore` liên kết vào cả 4. `Shared/` vào: app (tất cả), Monitor (`AppGroup`, `TokenCodec`, `Enforcer`), Shield (`AppGroup`, `TokenCodec`), Report (`AppGroup`, `TokenCodec`, `Theme`).

- [ ] **Step 1: Cài XcodeGen trên Mac** · Run: `brew install xcodegen` · Expected: `xcodegen --version` in ra 2.x.
- [ ] **Step 2: Viết `project.yml` và các file Shared**, đặt Team ID của người dùng vào `DEVELOPMENT_TEAM`.
- [ ] **Step 3: Sinh dự án và build** · Run: `xcodegen generate && xcodebuild -scheme TimeLimit -destination 'generic/platform=iOS' build` · Expected: `BUILD SUCCEEDED`.
- [ ] **Step 4: Màn spike tạm** trong `TimeLimitApp.swift`: nút xin quyền `.individual`, `FamilyActivityPicker`, nút "Ẩn" (`Enforcer.block` mode `.hide`), "Khoá" (mode `.lock`), "Mở lại" (`Enforcer.clearAll()`).
- [ ] **Step 5: Kiểm chứng trên iPhone thật** (chạy từ Xcode):
  - Chọn TikTok → "Ẩn" → Expected: icon biến khỏi màn hình chính và Thư viện ứng dụng; tìm trong Spotlight không ra.
  - "Mở lại" → Expected: icon trở lại.
  - "Khoá" → mở TikTok → Expected: màn chặn mặc định của iOS.
  - Ghi kết quả vào `docs/superpowers/spikes/2026-12-hide-lock.md`. **Nếu "Ẩn" không đạt: dừng, báo người dùng** (spec: chế độ ẩn lùi về khoá).
- [ ] **Step 6: Commit** `git add -A && git commit -m "chore: dự án Xcode, Enforcer và kết quả spike ẩn/khoá"`

---

### Task 5: Monitor extension (đếm ngưỡng, khoá/ẩn, thông báo, mở lại 00:00)

**Files:**
- Modify: `MonitorExtension/DeviceActivityMonitorExtension.swift`

**Interfaces:**
- Consumes: `LimitStore`, `BlockedStateStore`, `BlockedState`, `EventPlanner.parse`, `NotificationCopy.make`, `Enforcer`, `TokenCodec`, `AppGroup.directory`
- Produces: hành vi; không có API mới.

- [ ] **Step 1: Cài đặt** `class DeviceActivityMonitorExtension: DeviceActivityMonitor`:
  - `intervalDidStart(for:)` → `Enforcer.clearAll()`, lưu `BlockedState(day: today, limitIDs: [])`.
  - `eventDidReachThreshold(_ event:, activity:)` → `parse(event.rawValue)`; tìm `Limit` theo id (không thấy thì bỏ qua).
    - `.limit` → `Enforcer.block(limit)`, lưu `state.adding(id)`.
    - `.warn5` / `.warn1` → tên app: `TokenCodec.app(data).flatMap { Application(token: $0).localizedDisplayName }`; gửi `UNNotificationRequest` với `NotificationCopy.make`, identifier = tên sự kiện, `trigger: nil`.
  - Không giữ state trong bộ nhớ giữa các lần gọi; mỗi lần đọc file mới.
- [ ] **Step 2: Build** · Run: `xcodebuild -scheme TimeLimit -destination 'generic/platform=iOS' build` · Expected: `BUILD SUCCEEDED`.
- [ ] **Step 3: Kiểm thử tạm trên máy** bằng màn spike: thêm nút "Theo dõi 15 phút" gọi `startMonitoring` với `EventPlanner.events` cho limit 15 phút. Dùng TikTok: Expected: thông báo ở phút 10 và 14, app bị ẩn ở phút 15. Ghi kết quả vào file spike.
- [ ] **Step 4: Commit** `git commit -am "feat(monitor): khoá/ẩn khi hết giờ, cảnh báo 5 và 1 phút, mở lại lúc 00:00"`

---

### Task 6: MonitoringService và AuthorizationService

**Files:**
- Create: `App/Services/MonitoringService.swift`, `App/Services/AuthorizationService.swift`

**Interfaces:**
- Consumes: `LimitStore`, `BlockedStateStore`, `EventPlanner.events`, `Enforcer`, `AppGroup`
- Produces:
  - `@MainActor final class AuthorizationService: ObservableObject { @Published var status: AuthorizationStatus; func requestScreenTime() async -> Bool; func requestNotifications() async }`
  - `@MainActor final class MonitoringService: ObservableObject { @Published private(set) var limits: [Limit]; func save(_ updated: [Limit], removedIDs: Set<UUID>) throws; func delete(_ id: UUID) throws; func refreshOnActive() }`
    - `save`: ghi `limits.json`; `Enforcer.unblock` các limit có id trong `removedIDs` hoặc vừa sửa; `BlockedState.removing` các id đó; `stopMonitoring(["daily"])`; nếu danh sách khác rỗng thì `startMonitoring("daily", schedule 00:00–23:59 repeats, events)` với ngưỡng `DateComponents(minute: thresholdMinutes)`.
    - `refreshOnActive`: nếu `BlockedState.isStale(now)` → `Enforcer.clearAll()` và lưu state rỗng (Review Focus 2); đọc lại `limits`.

- [ ] **Step 1: Cài đặt** hai service.
- [ ] **Step 2: Build** · Expected: `BUILD SUCCEEDED`.
- [ ] **Step 3: Kiểm thử trên máy:** đặt TikTok 15 phút, dùng tới lúc bị ẩn, rồi sửa thành 30 phút qua spike → Expected: TikTok hiện lại ngay; dùng thêm tới phút 30 tổng → bị ẩn lại. Ghi lại kết quả (đây cũng là kiểm chứng spec mục 9.2).
- [ ] **Step 4: Commit** `git commit -am "feat(app): MonitoringService và AuthorizationService"`

---

### Task 7: Màn chặn (B3)

**Files:**
- Modify: `ShieldConfigExtension/ShieldConfigurationExtension.swift`

**Interfaces:**
- Consumes: `LimitStore`, `TokenCodec`, `ShieldCopy.make`, `AppGroup`

- [ ] **Step 1: Cài đặt** `ShieldConfigurationDataSource`: override `configuration(shielding application:)` và `configuration(shielding application:, in category:)`. Tìm limit có token khớp để lấy `minutesPerDay`; tên lấy `application.localizedDisplayName`. Trả `ShieldConfiguration(backgroundBlurStyle: nil, backgroundColor: #0E0F11, icon: SF Symbol "timer" tô #F5A524, title/subtitle màu #F2F3F4/#A0A6AD, primaryButtonLabel "Đóng" chữ #1A1200, primaryButtonBackgroundColor #F5A524, secondaryButtonLabel: nil)`.
- [ ] **Step 2: Build** · Expected: `BUILD SUCCEEDED`.
- [ ] **Step 3: Kiểm thử trên máy:** khoá TikTok → mở → Expected: nền tối, "Hết giờ TikTok hôm nay", "Bạn đã dùng đủ 1 giờ. / Hẹn gặp lại lúc 00:00.", một nút "Đóng" màu cam. Chụp màn hình lưu vào `docs/superpowers/spikes/`.
- [ ] **Step 4: Commit** `git commit -am "feat(shield): màn chặn theo mẫu B3"`

---

### Task 8: Report extension (vòng tròn + danh sách B1)

**Files:**
- Modify: `ReportExtension/TimeLimitReport.swift`
- Create: `ReportExtension/TodayReportScene.swift`, `ReportExtension/TodayReportView.swift`, `Shared/Theme.swift`

**Interfaces:**
- Consumes: `LimitStore`, `BlockedStateStore`, `Summary.status`, `Summary.ring`, `DurationFormat`, `TokenCodec`
- Produces: `extension DeviceActivityReport.Context { static let today = Self("today") }` (khai báo trong `Shared/AppGroup.swift` để app dùng chung)

- [ ] **Step 1: Cài đặt scene** `TodayReportScene: DeviceActivityReportScene`, `context = .today`. `makeConfiguration(representing data:)`: cộng `totalActivityDuration` theo token của app và nhóm (chỉ token có trong `limits`), đổi ra phút, tạo dòng cho mỗi limit bằng `Summary.status`, và vòng tròn bằng `Summary.ring`. Đọc `BlockedState`; nếu `isStale` thì coi như không có app nào bị khoá.
- [ ] **Step 2: Cài đặt view** theo B1:
  - Vòng tròn 236pt, nét 18pt, nền nét #24272B, phần còn lại #F5A524; giữa ghi "Còn lại" / `clock(remaining)` 40pt đậm / "trên \(long(total))".
  - Thẻ #1A1C1F bo 18. Mỗi dòng: `Label(token)` (icon + tên), cột phải:
    - `.remaining(m)` → `short(m)` + "còn lại" (cam nếu m ≤ 20)
    - `.hidden` → "Đã ẩn tới 00:00"
    - `.locked` → "Hết giờ" #FF9B7A
    - `.needsRepick` → "Chọn lại app"
- [ ] **Step 3: Build** · Expected: `BUILD SUCCEEDED`.
- [ ] **Step 4: Commit** `git commit -am "feat(report): vòng tròn và danh sách giới hạn hôm nay"`

---

### Task 9: Màn cấp quyền (B4) và điểm vào app

**Files:**
- Create: `App/Onboarding/OnboardingView.swift`
- Modify: `App/TimeLimitApp.swift` (bỏ màn spike)

**Interfaces:**
- Consumes: `AuthorizationService`, `MonitoringService`
- Produces: `TimeLimitApp` chọn `OnboardingView` khi `status != .approved`, ngược lại `HomeView`; sau khi cấp quyền xong và `limits` rỗng thì mở `LimitEditorView` dạng sheet với picker bật sẵn (spec 7b).

- [ ] **Step 1: Cài đặt `OnboardingView`** theo B4. Chữ chính xác:
  - Tiêu đề: "Cho phép theo dõi thời gian dùng app"
  - Mô tả: "Cần quyền Thời gian sử dụng của iOS để đếm phút và ẩn app khi hết giờ."
  - Ba dòng: "Chỉ ở trên máy bạn" / "Số liệu không gửi đi đâu cả."; "Không đọc nội dung" / "Chỉ biết bạn dùng app bao lâu."; "Tắt được bất cứ lúc nào" / "Trong Cài đặt › Thời gian sử dụng."
  - Nút "Tiếp tục", dòng nhỏ: "iOS sẽ hỏi bạn xác nhận ở bước sau."
  - Bị từ chối: thêm dòng #FF9B7A "Bạn chưa cho phép. Mở Cài đặt › Thời gian sử dụng để bật lại." và nút đổi chữ thành "Thử lại".
- [ ] **Step 2: Nối luồng:** "Tiếp tục" → `requestScreenTime()` → nếu được → `requestNotifications()` → vào Home.
- [ ] **Step 3: Build và chạy trên máy** (xoá app trước để thấy lần đầu) · Expected: B4 → hộp thoại Screen Time → hộp thoại thông báo → bảng giới hạn mới tự mở.
- [ ] **Step 4: Commit** `git commit -am "feat(app): màn cấp quyền lần đầu"`

---

### Task 10: Màn chính (B1) và danh sách quản lý

**Files:**
- Create: `App/Home/HomeView.swift`, `App/Home/ManageLimitsView.swift`

**Interfaces:**
- Consumes: `MonitoringService`, `DeviceActivityReport(.today, filter:)`, `LimitEditorView` (Task 11)
- Produces: `HomeView`, `ManageLimitsView(onEdit: (Limit) -> Void)`

- [ ] **Step 1: Cài đặt `HomeView`:**
  - Tiêu đề lớn "Hôm nay", nút "Sửa" góc phải. Không có link "Báo cáo tuần".
  - `DeviceActivityReport(.today, filter:)` với `segment: .daily(during: hôm nay 00:00 → bây giờ)`, `devices: .init([.iPhone])`, `applications`/`categories` = token của các limit.
  - Nút "Giới hạn mới" (cao 56, bo 28, #F5A524, chữ #1A1200) mở editor.
  - Không có limit: chữ giữa màn "Chưa có giới hạn nào" + nút.
  - `.onChange(of: scenePhase)` khi `.active` → `refreshOnActive()`, đổi `filter` để report vẽ lại.
- [ ] **Step 2: Cài đặt `ManageLimitsView`:** `List` các limit: `Label(token)` + `short(minutesPerDay)` + biểu tượng con mắt gạch nếu `effectiveMode == .hide`. Chạm → `onEdit`. `.swipeActions` "Xoá" → `MonitoringService.delete(id)`.
- [ ] **Step 3: Build và chạy** · Expected: B1 hiện vòng tròn và các dòng; xoá một limit đang ẩn thì app đó hiện lại ngay (Review Focus 5).
- [ ] **Step 4: Commit** `git commit -am "feat(app): màn chính và danh sách quản lý giới hạn"`

---

### Task 11: Bảng giới hạn mới / sửa (B2)

**Files:**
- Create: `App/Editor/LimitEditorModel.swift`, `App/Editor/LimitEditorView.swift`
- Test: `Packages/TimeLimitCore/Tests/TimeLimitCoreTests/EditorRulesTests.swift` + `Sources/TimeLimitCore/EditorRules.swift`

**Interfaces:**
- Consumes: `LimitRules`, `DurationFormat.short`, `TokenCodec`, `MonitoringService.save`
- Produces:
  - Core: `public enum EditorRules { static func step(_ m: Int, up: Bool) -> Int; static let presets: [(minutes: Int, label: String)] = [(15,"15p"),(30,"30p"),(60,"1 giờ"),(120,"2 giờ")] }`
  - `@MainActor final class LimitEditorModel: ObservableObject { @Published var selection: FamilyActivitySelection; @Published var rows: [Row]; @Published var hideWhenDone: Bool = true; init(editing: Limit?); func syncRowsWithSelection(); func applyPreset(_ m: Int); func buildLimits() -> (limits: [Limit], removedIDs: Set<UUID>) }`
  - `struct Row: Identifiable { id: UUID; kind: TargetKind; tokenData: Data; minutes: Int }`

- [ ] **Step 1: Test hỏng cho `EditorRules`**

```swift
func test_step() {
    XCTAssertEqual(EditorRules.step(60, up: true), 75); XCTAssertEqual(EditorRules.step(15, up: false), 15)
    XCTAssertEqual(EditorRules.step(480, up: true), 480)
}
func test_presets() { XCTAssertEqual(EditorRules.presets.map(\.minutes), [15, 30, 60, 120]) }
```

- [ ] **Step 2: Chạy test** · Run: `swift test --package-path Packages/TimeLimitCore` · Expected: FAIL rồi cài đặt `EditorRules` → PASS.
- [ ] **Step 3: Cài đặt model.** `syncRowsWithSelection` giữ số phút của dòng đã có, dòng mới mặc định 60. Sửa limit cũ: giữ `id`, và id đó nằm trong `removedIDs` để được mở khoá.
- [ ] **Step 4: Cài đặt view theo B2:**
  - Sheet có thanh kéo; "Huỷ" #A0A6AD bên trái, tiêu đề "Giới hạn mới" (sửa: "Sửa giới hạn"), "Lưu" #F5A524 đậm bên phải.
  - Dòng nhỏ "Mỗi app một giới hạn riêng" + nút "+ Thêm app" (mở `.familyActivityPicker`). Tạo mới thì picker tự mở khi sheet hiện.
  - Thẻ #23262A, mỗi dòng: `Label(token)`, nút − (40pt), `short(minutes)` rộng 72, nút +. "Đặt nhanh cho tất cả" 4 nút preset.
  - Công tắc "Ẩn app khi hết giờ" / "Tắt thì chỉ hiện màn chặn", tô #F5A524. Có dòng là nhóm app thì thêm chữ "Nhóm app sẽ bị khoá thay vì ẩn."
  - Dòng "Áp dụng — Mỗi ngày" (không bấm được). Chân trang: "Thời gian tính lại từ 0 lúc nửa đêm."
  - "Lưu" khi `rows` rỗng: không đóng, rung nhẹ và mở picker.
- [ ] **Step 5: Build và chạy** · Expected: tạo TikTok 60 phút + Facebook 30 phút; B1 hiện 2 dòng; vòng tròn "trên 1 giờ 30 phút".
- [ ] **Step 6: Commit** `git add -A && git commit -m "feat(app): bảng tạo và sửa giới hạn"`

---

### Task 12: Kiểm tra hiệu năng, pin và nghiệm thu

**Files:**
- Create: `docs/superpowers/acceptance/2026-12-acceptance.md` (kết quả)

- [ ] **Step 1: Unit test** · Run: `swift test --package-path Packages/TimeLimitCore` · Expected: tất cả PASS.
- [ ] **Step 2: Kiểm tra import của Monitor extension** · Run: `grep -h "^import" MonitorExtension/*.swift Shared/AppGroup.swift Shared/TokenCodec.swift Shared/Enforcer.swift | sort -u` · Expected: không có `SwiftUI`.
- [ ] **Step 3: Đo năng lượng:** Xcode › Debug Navigator › Energy Impact khi mở B1 30 giây · Expected: "Low". Instruments (Time Profiler, gắn vào `TimeLimitMonitor`) khi một ngưỡng bắn · Expected: mỗi lần dưới 50 ms.
- [ ] **Step 4: Đo khởi động và dung lượng:** cold start dưới 0,5 giây; file `.ipa` dưới 10 MB.
- [ ] **Step 5: Nghiệm thu trên iPhone thật**, ghi kết quả:
  1. Lần đầu: tới khi có giới hạn đầu tiên khoảng 6 lần chạm.
  2. Đang xem TikTok → thông báo còn 5, còn 1 → hết giờ thì TikTok biến mất.
  3. Chế độ khoá: màn chặn đúng B3.
  4. Qua 00:00 → TikTok hiện lại. Tắt máy trước 00:00, bật lại sau 00:00, mở app → TikTok hiện lại.
  5. Sửa giới hạn đang ẩn → app hiện lại ngay; xoá → hiện lại ngay.
  6. Dùng thật 2 ngày → Cài đặt › Pin: app gần 0% hoạt động nền.
- [ ] **Step 6: Commit** `git add -A && git commit -m "test: nghiệm thu hiệu năng, pin và luồng chính"`
