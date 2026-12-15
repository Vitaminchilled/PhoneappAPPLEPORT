import SwiftUI

struct ArtistAnalyticsView: View {
    var onBroadcastToGroup: (String) -> Void = { _ in }

    @State private var analytics: ArtistAnalyticsResponse?
    @State private var selectedGroupCode: String?
    @State private var isLoading = false
    @State private var loadGeneration = 0
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    BlinkHeroBanner(
                        kind: .analytics,
                        title: "Subscriber Analytics",
                        subtitle: "Monthly engagement, invite groups & ESP32 beacon adoption"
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

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Monthly Activity")
                                .font(.headline)
                                .foregroundStyle(BlinkColors.textPrimary)
                            Text("Broadcast volume & fan alert opens by month")
                                .font(.caption)
                                .foregroundStyle(BlinkColors.textSecondary)

                            BlinkMonthlyBarChartView(
                                data: analytics.monthlyActivity,
                                barLabel: "Broadcasts",
                                lineLabel: "Alert Opens"
                            )
                            .padding(.top, 4)
                        }
                        .blinkCard()

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Invite Group Breakdown")
                                .font(.headline)
                                .foregroundStyle(BlinkColors.textPrimary)
                            Text("Tap any invite group to inspect members, status & send targeted alerts")
                                .font(.caption)
                                .foregroundStyle(BlinkColors.textSecondary)

                            BlinkGroupBreakdownChartView(
                                entries: analytics.groupActivity.map { grp in
                                    BlinkGroupBreakdownBarEntry(
                                        id: grp.code,
                                        title: "\(grp.groupName) (\(grp.code))",
                                        subtitle: "\(grp.activeEsp32Count) ESP32s • \(grp.broadcastsSent) broadcasts • \(grp.openRatePercent)% open",
                                        value: grp.memberCount,
                                        badgeText: "\(grp.memberCount) fans"
                                    )
                                },
                                onRowTap: { entry in
                                    selectedGroupCode = entry.id
                                }
                            )
                        }
                        .blinkCard()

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
                                            Text("Joined \(fan.joinedAt)\(formatGroupTag(for: fan))")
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
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $selectedGroupCode) { code in
                InviteGroupDetailView(
                    inviteCode: code,
                    onBroadcastToGroup: onBroadcastToGroup
                )
            }
            .animation(.spring(response: 0.36, dampingFraction: 0.8), value: analytics?.totalSubscribers)
            .refreshable {
                await loadAnalytics()
            }
            .task {
                await loadAnalytics()
            }
        }
    }

    private func formatGroupTag(for fan: FanRosterEntry) -> String {
        let groupName = fan.groupName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let inviteCode = fan.inviteCode?.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanName = (groupName?.isEmpty == false) ? groupName : nil
        let cleanCode = (inviteCode?.isEmpty == false) ? inviteCode : nil
        switch (cleanName, cleanCode) {
        case let (name?, code?):
            return " • \(name) (\(code))"
        case let (name?, nil):
            return " • \(name)"
        case let (nil, code?):
            return " • \(code)"
        case (nil, nil):
            return ""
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
        loadGeneration += 1
        let generation = loadGeneration
        isLoading = true
        errorMessage = nil
        defer {
            if generation == loadGeneration {
                isLoading = false
            }
        }
        do {
            let loaded = try await ApiClient.shared.getArtistAnalytics()
            guard generation == loadGeneration else { return }
            analytics = loaded
        } catch is CancellationError {
            return
        } catch {
            guard generation == loadGeneration else { return }
            errorMessage = error.localizedDescription
        }
    }
}
