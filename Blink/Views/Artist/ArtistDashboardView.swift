import SwiftUI

struct ArtistDashboardView: View {
    @EnvironmentObject private var session: AppSessionStore

    var body: some View {
        VStack(spacing: 0) {
            BlinkDashboardHeader(
                title: "Blink Studio",
                subtitle: "Broadcasts, Invites & Insights",
                onLogout: { session.logout() }
            )

            TabView {
                BroadcastView()
                    .tabItem {
                        Label("Broadcast", systemImage: "dot.radiowaves.left.and.right")
                    }

                InviteCodesView()
                    .tabItem {
                        Label("Invites", systemImage: "ticket.fill")
                    }

                ArtistAnalyticsView()
                    .tabItem {
                        Label("Analytics", systemImage: "chart.bar.fill")
                    }
            }
            .tint(BlinkColors.brandPrimary)
        }
        .background(BlinkColors.surfaceBg.ignoresSafeArea())
    }
}
