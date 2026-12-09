import SwiftUI

struct RootRouterView: View {
    @EnvironmentObject private var session: AppSessionStore

    var body: some View {
        Group {
            if session.isAuthenticated {
                switch session.currentRole {
                case .fan:
                    FanDashboardView()
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                case .artist:
                    ArtistDashboardView()
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                case .admin:
                    AdminDashboardView()
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                }
            } else {
                LoginView()
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.85), value: session.isAuthenticated)
    }
}
