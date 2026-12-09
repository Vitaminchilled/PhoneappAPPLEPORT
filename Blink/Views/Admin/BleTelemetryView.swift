import SwiftUI

struct BleTelemetryView: View {
    @State private var summary: BleTelemetrySummary?
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                BlinkHeroBanner(
                    kind: .telemetry,
                    title: "BLE Fleet Telemetry",
                    subtitle: "Live ESP32 node health, LED states & admin audit events"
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
        .refreshable {
            await loadTelemetry()
        }
        .task {
            await loadTelemetry()
        }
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
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            summary = try await ApiClient.shared.getBleTelemetry()
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
