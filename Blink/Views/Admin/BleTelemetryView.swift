import SwiftUI

struct BleTelemetryView: View {
    @State private var summary: BleTelemetrySummary?
    @State private var platformAnalytics: AdminPlatformAnalytics?
    @State private var selectedArtistId: Int? = nil
    @State private var isLoading = false
    @State private var loadGeneration = 0
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                BlinkHeroBanner(
                    kind: .telemetry,
                    title: "BLE Fleet & Platform Analytics",
                    subtitle: "Live ESP32 node health, creator engagement graphs & audit logs"
                )
                .blinkEntrance(delay: 0.02)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(BlinkColors.errorRed)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let summary {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        telemetryPill(label: "Active", value: "\(summary.activeNodes)", color: BlinkColors.brandPrimary)
                        telemetryPill(label: "Blinking", value: "\(summary.blinkingNodes)", color: BlinkColors.brandPulse)
                        telemetryPill(label: "Solid On", value: "\(summary.solidOnNodes)", color: BlinkColors.successGreen)
                    }

                    VStack(spacing: 8) {
                        HStack(spacing: 12) {
                            Label("24h Disconnects: \(summary.disconnectsLast24h)", systemImage: "wifi.slash")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(BlinkColors.textSecondary)
                            Spacer()
                            Label("Write Retries: \(summary.writeRetriesLast24h)", systemImage: "arrow.triangle.2.circlepath")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(BlinkColors.textSecondary)
                        }
                        HStack(spacing: 12) {
                            let totalSessions = max(1, summary.activeNodes + summary.disconnectsLast24h)
                            let successRate = Int((Double(summary.activeNodes) / Double(totalSessions) * 100.0).rounded())
                            let dropRate = 100 - successRate
                            Label("Connection Health: \(successRate)%", systemImage: "checkmark.circle.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(BlinkColors.successGreen)
                            Spacer()
                            Label("Drop Rate: \(dropRate)%", systemImage: "exclamationmark.triangle.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(dropRate > 15 ? BlinkColors.errorRed : BlinkColors.textSecondary)
                        }
                    }
                    .blinkCard(padding: 12)

                    if let analytics = platformAnalytics {
                        platformAnalyticsSection(analytics)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Recent Events & Audit Log")
                                .font(.headline)
                                .foregroundStyle(BlinkColors.textPrimary)
                            Spacer()
                            Button("Refresh") {
                                Task { await loadTelemetry() }
                            }
                            .buttonStyle(BlinkSecondaryButtonStyle())
                        }

                        if summary.recentEvents.isEmpty {
                            Text("No recent BLE or audit events recorded.")
                                .font(.caption)
                                .foregroundStyle(BlinkColors.textSecondary)
                                .padding(.vertical, 6)
                        } else {
                            ForEach(Array(summary.recentEvents.enumerated()), id: \.offset) { index, event in
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(event.eventType)
                                            .font(.subheadline.weight(.semibold).monospaced())
                                            .foregroundStyle(BlinkColors.textPrimary)
                                        Text(event.macAddress)
                                            .font(.caption.monospaced())
                                            .foregroundStyle(BlinkColors.textSecondary)
                                    }
                                    Spacer()
                                    Text(event.timestamp)
                                        .font(.caption2)
                                        .foregroundStyle(BlinkColors.textSecondary.opacity(0.85))
                                }
                                .padding(.vertical, 4)
                                if index < summary.recentEvents.count - 1 {
                                    Divider()
                                }
                            }
                        }
                    }
                    .blinkCard()
                } else if isLoading {
                    ProgressView("Loading telemetry...")
                        .padding(.top, 32)
                }
            }
            .padding(16)
        }
        .background(BlinkDashboardBackdrop())
        .animation(.spring(response: 0.36, dampingFraction: 0.8), value: summary?.recentEvents.count)
        .animation(.spring(response: 0.32, dampingFraction: 0.85), value: selectedArtistId)
        .refreshable {
            await loadTelemetry()
        }
        .task {
            await loadTelemetry()
        }
    }

    @ViewBuilder
    private func platformAnalyticsSection(_ analytics: AdminPlatformAnalytics) -> some View {
        let selectedArtist = selectedArtistId.flatMap { targetId in
            analytics.approvedArtists.first(where: { $0.artistId == targetId })
        }

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Platform Analytics")
                    .font(.headline)
                    .foregroundStyle(BlinkColors.textPrimary)
                Spacer()
                if selectedArtist != nil {
                    Button("View Global") {
                        selectedArtistId = nil
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(BlinkColors.brandPrimary)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Analytics Scope")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(BlinkColors.textSecondary)

                Picker("Analytics Scope", selection: $selectedArtistId) {
                    Text("Global Platform (\(analytics.totalApprovedArtists) Approved Artists)")
                        .tag(Optional<Int>.none)
                    ForEach(analytics.approvedArtists) { artist in
                        Text("\(artist.stageName) (\(artist.totalSubscribers) fans)")
                            .tag(Optional<Int>.some(artist.artistId))
                    }
                }
                .pickerStyle(.menu)
                .tint(BlinkColors.brandPrimaryDark)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(BlinkColors.inputBg)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(BlinkColors.cardStroke, lineWidth: 1.2)
                )
            }

            if let artist = selectedArtist {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Artist: \(artist.stageName) (\(artist.email))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(BlinkColors.textPrimary)
                    Text("Subscribers: \(artist.totalSubscribers)  •  ESP32s: \(artist.activeEsp32Devices)  •  Groups: \(artist.inviteGroupCount)")
                        .font(.caption)
                        .foregroundStyle(BlinkColors.textSecondary)
                    Text("Broadcasts Sent: \(artist.broadcastsSent)  •  Avg Open Rate: \(artist.averageOpenRatePercent)%")
                        .font(.caption)
                        .foregroundStyle(BlinkColors.textSecondary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(BlinkColors.brandPrimaryContainer.opacity(0.6))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 6) {
                    Text("\(artist.stageName) — Monthly Activity")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(BlinkColors.textPrimary)
                    Text("Broadcasts & alert opens for \(artist.stageName)")
                        .font(.caption)
                        .foregroundStyle(BlinkColors.textSecondary)

                    BlinkMonthlyBarChartView(
                        data: artist.monthlyActivity,
                        barLabel: "Broadcasts",
                        lineLabel: "Opens"
                    )
                    .padding(.top, 2)
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text("\(artist.stageName) — Invite Group Breakdown")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(BlinkColors.textPrimary)
                    Text("Members, connected ESP32s, and open rate per invite code group")
                        .font(.caption)
                        .foregroundStyle(BlinkColors.textSecondary)

                    BlinkGroupBreakdownChartView(
                        entries: artist.groupActivity.map { grp in
                            BlinkGroupBreakdownBarEntry(
                                id: grp.code,
                                title: "\(grp.groupName) (\(grp.code))",
                                subtitle: "\(grp.activeEsp32Count) ESP32s • \(grp.broadcastsSent) broadcasts • \(grp.openRatePercent)% open",
                                value: grp.memberCount,
                                badgeText: "\(grp.memberCount) fans"
                            )
                        }
                    )
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Approved Artists: \(analytics.totalApprovedArtists)  •  Total Fans: \(analytics.totalFans)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(BlinkColors.textPrimary)
                    Text("Total Broadcasts: \(analytics.totalBroadcasts)  •  Fleet ESP32s: \(analytics.totalActiveEsp32s)  •  Avg Open: \(analytics.globalOpenRatePercent)%")
                        .font(.caption)
                        .foregroundStyle(BlinkColors.textSecondary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(BlinkColors.brandPrimaryContainer.opacity(0.6))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 6) {
                    Text("Global Month-by-Month Activity")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(BlinkColors.textPrimary)
                    Text("Platform broadcasts & alert opens across all approved artists")
                        .font(.caption)
                        .foregroundStyle(BlinkColors.textSecondary)

                    BlinkMonthlyBarChartView(
                        data: analytics.globalMonthlyActivity,
                        barLabel: "Global Broadcasts",
                        lineLabel: "Global Opens"
                    )
                    .padding(.top, 2)
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Approved Artists Reach & Activity")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(BlinkColors.textPrimary)
                    Text("Tap any approved artist to inspect their individual graphs & groups")
                        .font(.caption)
                        .foregroundStyle(BlinkColors.textSecondary)

                    BlinkGroupBreakdownChartView(
                        entries: analytics.approvedArtists.map { artist in
                            BlinkGroupBreakdownBarEntry(
                                id: "\(artist.artistId)",
                                title: artist.stageName,
                                subtitle: "\(artist.activeEsp32Devices) ESP32s • \(artist.broadcastsSent) broadcasts • \(artist.inviteGroupCount) groups • \(artist.averageOpenRatePercent)% open",
                                value: artist.totalSubscribers,
                                badgeText: "\(artist.totalSubscribers) fans"
                            )
                        },
                        onRowTap: { entry in
                            if let id = Int(entry.id) {
                                selectedArtistId = id
                            }
                        }
                    )
                }
            }
        }
        .blinkCard()
    }

    private func telemetryPill(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2.weight(.heavy))
                .foregroundStyle(color)
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(BlinkColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .blinkCard(padding: 12)
    }

    private func loadTelemetry() async {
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
            let loaded = try await ApiClient.shared.getBleTelemetry()
            guard generation == loadGeneration else { return }
            summary = loaded

            var resolvedAnalytics = loaded.platformAnalytics
            if resolvedAnalytics == nil {
                do {
                    resolvedAnalytics = try await ApiClient.shared.getAdminAnalytics()
                } catch is CancellationError {
                    return
                } catch {
                    // Keep telemetry visible even if standalone admin analytics fails
                }
            }
            guard generation == loadGeneration else { return }
            platformAnalytics = resolvedAnalytics

            if let currentSelectedId = selectedArtistId {
                let stillApproved = resolvedAnalytics?.approvedArtists.contains(where: { $0.artistId == currentSelectedId }) ?? false
                if !stillApproved {
                    selectedArtistId = nil
                }
            }
        } catch is CancellationError {
            return
        } catch {
            guard generation == loadGeneration else { return }
            errorMessage = error.localizedDescription
        }
    }
}
