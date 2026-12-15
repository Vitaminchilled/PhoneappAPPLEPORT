import SwiftUI

struct ArtistDashboardView: View {
    private enum ArtistTab: Hashable {
        case broadcast
        case invites
        case analytics
    }

    @EnvironmentObject private var session: AppSessionStore
    @State private var selectedTab: ArtistTab = .broadcast
    @State private var prefillBroadcastCode: String?
    @State private var prefillRequestId = UUID()

    var body: some View {
        VStack(spacing: 0) {
            BlinkDashboardHeader(
                title: "Blink Studio",
                subtitle: "Broadcasts, Invites & Insights",
                onLogout: { session.logout() }
            )

            TabView(selection: $selectedTab) {
                BroadcastView(
                    prefillInviteCode: prefillBroadcastCode,
                    prefillRequestId: prefillRequestId
                )
                .tabItem {
                    Label("Broadcast", systemImage: "dot.radiowaves.left.and.right")
                }
                .tag(ArtistTab.broadcast)

                InviteCodesView(onBroadcastToGroup: routeToBroadcast(for:))
                    .tabItem {
                        Label("Invites", systemImage: "ticket.fill")
                    }
                    .tag(ArtistTab.invites)

                ArtistAnalyticsView(onBroadcastToGroup: routeToBroadcast(for:))
                    .tabItem {
                        Label("Analytics", systemImage: "chart.bar.fill")
                    }
                    .tag(ArtistTab.analytics)
            }
            .tint(BlinkColors.brandPrimary)
        }
        .background(BlinkColors.surfaceBg.ignoresSafeArea())
    }

    private func routeToBroadcast(for inviteCode: String) {
        prefillBroadcastCode = inviteCode
        prefillRequestId = UUID()
        selectedTab = .broadcast
    }
}
