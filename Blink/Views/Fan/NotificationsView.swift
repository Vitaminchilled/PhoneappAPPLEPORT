import SwiftUI

struct NotificationsView: View {
    @EnvironmentObject private var bleManager: BleManager
    @Environment(\.openURL) private var openURL

    @State private var notifications: [NotificationItem] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                BlinkHeroBanner(
                    kind: .alerts,
                    title: "Live Alerts",
                    subtitle: "Tap an unread alert to mark read & clear your Blink LED"
                )

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(BlinkColors.errorRed)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if isLoading && notifications.isEmpty {
                    ProgressView("Loading alerts...")
                        .padding(.top, 32)
                } else if notifications.isEmpty {
                    Text("No alerts yet. Subscribe to artists to get live Blink notifications.")
                        .font(.subheadline)
                        .foregroundStyle(BlinkColors.textSecondary)
                        .padding(.top, 32)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(notifications) { alert in
                            alertCard(alert)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(BlinkColors.surfaceBg)
        .refreshable {
            await loadNotifications()
        }
        .task {
            await loadNotifications()
        }
    }

    private func alertCard(_ alert: NotificationItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                if !alert.readStatus {
                    Circle()
                        .fill(BlinkColors.brandAccent)
                        .frame(width: 10, height: 10)
                        .shadow(color: BlinkColors.brandAccent.opacity(0.6), radius: 4)
                }
                Text(alert.title)
                    .font(.headline)
                    .foregroundStyle(BlinkColors.textPrimary)
                Spacer()
            }

            Text(alert.message)
                .font(.subheadline)
                .foregroundStyle(BlinkColors.textSecondary)

            Text(alert.createdAt)
                .font(.caption)
                .foregroundStyle(BlinkColors.textSecondary.opacity(0.8))

            if let urlStr = alert.linkUrl, let url = URL(string: urlStr) {
                Button(alert.linkLabel ?? "Open Link") {
                    openURL(url)
                }
                .buttonStyle(BlinkSecondaryButtonStyle())
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .blinkCard()
        .contentShape(Rectangle())
        .onTapGesture {
            if !alert.readStatus {
                Task { await markRead(alert) }
            }
        }
    }

    private func loadNotifications() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let list = try await ApiClient.shared.getNotifications()
            notifications = list
            if list.contains(where: { !$0.readStatus }) {
                bleManager.queueWrite(.blink)
            } else {
                bleManager.queueWrite(.off)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func markRead(_ alert: NotificationItem) async {
        do {
            _ = try await ApiClient.shared.markAsRead(notificationId: alert.notificationId)
            if let idx = notifications.firstIndex(where: { $0.notificationId == alert.notificationId }) {
                notifications[idx].readStatus = true
            }
            if !notifications.contains(where: { !$0.readStatus }) {
                bleManager.queueWrite(.off)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
