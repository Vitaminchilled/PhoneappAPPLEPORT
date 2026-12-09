import SwiftUI

struct FanDashboardView: View {
    @EnvironmentObject private var session: AppSessionStore

    var body: some View {
        VStack(spacing: 0) {
            BlinkDashboardHeader(
                title: "Blink Fan Hub",
                subtitle: "Live Alerts, ESP32 Beacon & Artists",
                onLogout: { session.logout() }
            )

            TabView {
                NotificationsView()
                    .tabItem {
                        Label("Alerts", systemImage: "bell.badge.fill")
                    }

                Esp32View()
                    .tabItem {
                        Label("My ESP32", systemImage: "cpu.fill")
                    }

                SubscriptionsView()
                    .tabItem {
                        Label("Artists", systemImage: "music.mic")
                    }
            }
            .tint(BlinkColors.brandPrimary)
        }
        .background(BlinkColors.surfaceBg.ignoresSafeArea())
    }
}
