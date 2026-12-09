import SwiftUI

struct AdminDashboardView: View {
    @EnvironmentObject private var session: AppSessionStore

    var body: some View {
        VStack(spacing: 0) {
            BlinkDashboardHeader(
                title: "Blink Admin",
                subtitle: "Verification, Moderation & BLE Fleet",
                onLogout: { session.logout() }
            )

            TabView {
                ArtistVerificationView()
                    .tabItem {
                        Label("Verify", systemImage: "checkmark.shield.fill")
                    }

                ModerationView()
                    .tabItem {
                        Label("Moderation", systemImage: "exclamationmark.shield.fill")
                    }

                BleTelemetryView()
                    .tabItem {
                        Label("BLE Fleet", systemImage: "antenna.radiowaves.left.and.right")
                    }
            }
            .tint(BlinkColors.brandPrimary)
        }
        .background(BlinkColors.surfaceBg.ignoresSafeArea())
    }
}
