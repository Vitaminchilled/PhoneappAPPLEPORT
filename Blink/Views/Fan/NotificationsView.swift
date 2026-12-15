import SwiftUI
import UserNotifications

struct NotificationsView: View {
    @EnvironmentObject private var bleManager: BleManager
    @Environment(\.openURL) private var openURL

    @State private var notifications: [NotificationItem] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var markingIds: Set<Int> = []

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                BlinkHeroBanner(
                    kind: .alerts,
                    title: "Live Alerts",
                    subtitle: "Tap an unread alert to mark read & clear your Blink LED"
                )
                .blinkEntrance(delay: 0.02)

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
        .background(BlinkDashboardBackdrop())
        .animation(.spring(response: 0.36, dampingFraction: 0.8), value: notifications.map { "\($0.notificationId)-\($0.readStatus)" })
        .refreshable {
            await loadNotifications()
        }
        .task {
            await loadNotifications()
        }
    }

    private func alertCard(_ alert: NotificationItem) -> some View {
        let artist = alert.artistName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let group = alert.groupName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let code = alert.inviteCode?.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanArtist = (artist?.isEmpty == false) ? artist : nil
        let cleanGroup = (group?.isEmpty == false) ? group : nil
        let cleanCode = (code?.isEmpty == false) ? code : nil
        let isGroupTargeted = cleanGroup != nil || cleanCode != nil

        return VStack(alignment: .leading, spacing: 8) {
            if cleanArtist != nil || isGroupTargeted {
                HStack(spacing: 6) {
                    if let avatarUrl = validWebURL(from: alert.artistAvatarUrl) {
                        AsyncImage(url: avatarUrl) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Image(systemName: "music.mic")
                                .font(.caption2)
                                .foregroundStyle(BlinkColors.brandPrimary)
                        }
                        .frame(width: 18, height: 18)
                        .clipShape(Circle())
                    }

                    Text(sourceBadgeText(artist: cleanArtist, group: cleanGroup, code: cleanCode))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(isGroupTargeted ? BlinkColors.brandPrimaryDark : BlinkColors.textSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(isGroupTargeted ? BlinkColors.brandPrimaryContainer : BlinkColors.brandAccentContainer)
                        .clipShape(Capsule())
                        .lineLimit(1)
                }
            }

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

            Text(BlinkDateFormatter.formatAlertTimestamp(alert.createdAt))
                .font(.caption)
                .foregroundStyle(BlinkColors.textSecondary.opacity(0.8))

            if let url = validWebURL(from: alert.linkUrl) {
                let trimmedLabel = alert.linkLabel?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let buttonLabel = trimmedLabel.isEmpty ? "Open Link" : trimmedLabel
                Button(buttonLabel) {
                    openURL(url)
                }
                .buttonStyle(BlinkSecondaryButtonStyle())
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .blinkCard()
        .opacity(alert.readStatus ? 0.65 : 1.0)
        .contentShape(Rectangle())
        .onTapGesture {
            if !alert.readStatus && !markingIds.contains(alert.notificationId) {
                BlinkHaptics.impact(.light)
                Task { await markRead(alert) }
            }
        }
    }

    private func sourceBadgeText(artist: String?, group: String?, code: String?) -> String {
        if group != nil || code != nil {
            let groupText: String
            switch (group, code) {
            case let (g?, c?):
                groupText = "\(g) (\(c))"
            case let (g?, nil):
                groupText = g
            case let (nil, c?):
                groupText = c
            case (nil, nil):
                groupText = ""
            }
            if let artist {
                return "\(artist) • \(groupText)"
            }
            return groupText
        }
        return "\(artist ?? "Artist") • Global Broadcast"
    }

    private func validWebURL(from raw: String?) -> URL? {
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty,
              let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              (scheme == "http" || scheme == "https"),
              url.host != nil else {
            return nil
        }
        return url
    }

    private func loadNotifications() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let list = try await ApiClient.shared.getNotifications()
            notifications = list
            let unreadCount = list.filter { !$0.readStatus }.count
            try? await UNUserNotificationCenter.current().setBadgeCount(unreadCount)

            if bleManager.isConnected || TokenManager.shared.getSavedEsp32Identifier() != nil {
                if unreadCount > 0 {
                    bleManager.queueWrite(.blink)
                } else {
                    bleManager.queueWrite(.off)
                }
            }
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func markRead(_ alert: NotificationItem) async {
        guard markingIds.insert(alert.notificationId).inserted else { return }
        defer { markingIds.remove(alert.notificationId) }

        do {
            _ = try await ApiClient.shared.markAsRead(notificationId: alert.notificationId)
            if let idx = notifications.firstIndex(where: { $0.notificationId == alert.notificationId }) {
                notifications[idx].readStatus = true
            }
            let unreadCount = notifications.filter { !$0.readStatus }.count
            try? await UNUserNotificationCenter.current().setBadgeCount(unreadCount)
            if unreadCount == 0 && (bleManager.isConnected || TokenManager.shared.getSavedEsp32Identifier() != nil) {
                bleManager.queueWrite(.off)
            }
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
