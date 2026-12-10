import DeviceActivity
import FamilyControls
import ManagedSettings
import SwiftUI
import TimeLimitCore

/// Bảng đang mở: tạo mới hoặc sửa một giới hạn.
enum EditorTarget: Identifiable {
    case new
    case edit(Limit)

    var id: String {
        switch self {
        case .new: return "new"
        case .edit(let l): return l.id.uuidString
        }
    }
}

/// B1 – Hôm nay.
struct HomeView: View {
    @EnvironmentObject private var monitoring: MonitoringService
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("didAutoOpenEditor") private var didAutoOpenEditor = false
    @State private var editor: EditorTarget?
    @State private var showManage = false
    @State private var filter = HomeView.makeFilter(limits: [])

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if monitoring.limits.isEmpty {
                    Spacer()
                    Text("Chưa có giới hạn nào")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.sub)
                    Spacer()
                } else {
                    DeviceActivityReport(.today, filter: filter)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                Button { editor = .new } label: {
                    Text("Giới hạn mới")
                        .font(.headline)
                        .foregroundStyle(Theme.onAccent)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(Theme.accent, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Hôm nay")
            .toolbar {
                if !monitoring.limits.isEmpty {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Sửa") { showManage = true }.foregroundStyle(Theme.accent)
                    }
                }
            }
            .toolbarBackground(Theme.bg, for: .navigationBar)
        }
        .sheet(item: $editor) { target in
            LimitEditorView(target: target)
                .environmentObject(monitoring)
        }
        .sheet(isPresented: $showManage) {
            ManageLimitsView { limit in
                showManage = false
                // Đợi sheet quản lý đóng rồi mới mở bảng sửa.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { editor = .edit(limit) }
            }
            .environmentObject(monitoring)
        }
        .onAppear {
            monitoring.refreshOnActive()
            filter = Self.makeFilter(limits: monitoring.limits)
            // Lần đầu sau khi cấp quyền: mở thẳng bảng "Giới hạn mới".
            if monitoring.limits.isEmpty && !didAutoOpenEditor {
                didAutoOpenEditor = true
                editor = .new
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                monitoring.refreshOnActive()
                filter = Self.makeFilter(limits: monitoring.limits)
            }
        }
        .onChange(of: monitoring.limits) { limits in
            filter = Self.makeFilter(limits: limits)
        }
    }

    static func makeFilter(limits: [Limit]) -> DeviceActivityFilter {
        let start = Calendar.current.startOfDay(for: Date())
        let apps = Set(limits.compactMap { $0.kind == .app ? TokenCodec.app($0.tokenData) : nil })
        let cats = Set(limits.compactMap { $0.kind == .category ? TokenCodec.category($0.tokenData) : nil })
        return DeviceActivityFilter(
            segment: .daily(during: DateInterval(start: start, end: max(Date(), start.addingTimeInterval(1)))),
            users: .all,
            devices: .init([.iPhone]),
            applications: apps,
            categories: cats,
            webDomains: []
        )
    }
}
