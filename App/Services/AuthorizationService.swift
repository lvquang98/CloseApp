import FamilyControls
import Foundation
import UserNotifications

@MainActor
final class AuthorizationService: ObservableObject {
    @Published var status: AuthorizationStatus = AuthorizationCenter.shared.authorizationStatus
    /// true sau khi người dùng bấm "Tiếp tục" mà iOS trả về từ chối.
    @Published var denied = false

    func requestScreenTime() async -> Bool {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch {
            // Bị từ chối hoặc huỷ: đọc lại trạng thái bên dưới.
        }
        status = AuthorizationCenter.shared.authorizationStatus
        denied = status != .approved
        return status == .approved
    }

    func requestNotifications() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    func refresh() {
        status = AuthorizationCenter.shared.authorizationStatus
    }
}
