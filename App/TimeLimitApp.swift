import FamilyControls
import SwiftUI

@main
struct TimeLimitApp: App {
    @StateObject private var auth = AuthorizationService()
    @StateObject private var monitoring = MonitoringService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(auth)
                .environmentObject(monitoring)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var auth: AuthorizationService

    var body: some View {
        Group {
            if auth.status == .approved {
                HomeView()
            } else {
                OnboardingView()
            }
        }
        .background(Theme.bg.ignoresSafeArea())
    }
}
