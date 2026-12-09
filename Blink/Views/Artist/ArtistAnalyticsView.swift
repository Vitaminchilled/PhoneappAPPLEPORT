import SwiftUI

struct ArtistAnalyticsView: View {
    @State private var analytics: ArtistAnalyticsResponse?
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                BlinkHeroBanner(
                    kind: .analytics,
                    title: "Subscriber Analytics",
                    subtitle: "Live fan reach & ESP32 beacon adoption"
                )
                .blinkEntrance(delay: 0.02)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(BlinkColors.errorRed)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let analytics {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        metricTile(title: "Subscribers", value: "\(analytics.totalSubscribers)", icon: "person.3.fill")
                        metricTile(title: "Active ESP32s", value: "\(analytics.activeEsp32Devices)", icon: "cpu.fill")
                        metricTile(title: "Broadcasts Sent", value: "\(analytics.broadcastsSent)", icon: "paperplane.fill")
                        metricTile(title: "Avg Open Rate", value: "\(analytics.averageOpenRatePercent)%", icon: "eye.fill")
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Fan Roster")
                                .font(.headline)
                                .foregroundStyle(BlinkColors.textPrimary)
                            Spacer()
                            Button("Refresh") {
                                Task { await loadAnalytics() }
                            }
                            .buttonStyle(BlinkSecondaryButtonStyle())
                        }

                        if analytics.fans.isEmpty {
                            Text("No subscribers in your fan roster yet.")
                                .font(.caption)
                                .foregroundStyle(BlinkColors.textSecondary)
                                .padding(.vertical, 6)
                        } else {
                            ForEach(analytics.fans) { fan in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(fan.displayName)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(BlinkColors.textPrimary)
                                        Text("Joined \(fan.joinedAt)")
                                            .font(.caption)
                                            .foregroundStyle(BlinkColors.textSecondary)
                                    }
                                    Spacer()
                                    Text(fan.hasEsp32Connected ? "ESP32 Connected" : "No ESP32")
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(fan.hasEsp32Connected ? BlinkColors.successContainer : BlinkColors.brandPrimaryContainer)
                                        .foregroundStyle(fan.hasEsp32Connected ? BlinkColors.successGreen : BlinkColors.textSecondary)
                                        .clipShape(Capsule())
                                }
                                .padding(.vertical, 6)
                                if fan.id != analytics.fans.last?.id {
                                    Divider()
                                }
                            }
                        }
                    }
                    .blinkCard()
                } else if isLoading {
                    ProgressView("Loading analytics...")
                        .padding(.top, 32)
                }
            }
            .padding(16)
        }
        .background(BlinkDashboardBackdrop())
        .animation(.spring(response: 0.36, dampingFraction: 0.8), value: analytics?.totalSubscribers)
        .refreshable {
            await loadAnalytics()
        }
        .task {
            await loadAnalytics()
        }
    }

    private func metricTile(title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(BlinkColors.brandPrimary)
            Text(value)
                .font(.title2.weight(.heavy))
                .foregroundStyle(BlinkColors.textPrimary)
            Text(title)
                .font(.caption)
                .foregroundStyle(BlinkColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .blinkCard(padding: 14)
    }

    private func loadAnalytics() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            analytics = try await ApiClient.shared.getArtistAnalytics()
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
