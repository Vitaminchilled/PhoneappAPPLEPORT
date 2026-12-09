import SwiftUI

struct RootRouterView: View {
    @EnvironmentObject private var session: AppSessionStore

    var body: some View {
        Group {
            if session.isAuthenticated {
                switch session.currentRole {
                case .fan:
                    FanDashboardView()
                case .artist:
                    ArtistDashboardView()
                case .admin:
                    AdminDashboardView()
                }
            } else {
                LoginView()
            }
        }
        .animation(.easeInOut(duration: 0.22), value: session.isAuthenticated)
    }
}
