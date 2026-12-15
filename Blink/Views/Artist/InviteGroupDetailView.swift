import SwiftUI
import UIKit

struct InviteGroupDetailView: View {
    let inviteCode: String
    var onBroadcastToGroup: (String) -> Void = { _ in }

    @Environment(\.dismiss) private var dismiss

    @State private var detail: InviteGroupDetailResponse?
    @State private var isLoading = false
    @State private var isUpdatingStatus = false
    @State private var errorMessage: String?
    @State private var feedbackBanner: String?
    @State private var isFeedbackError = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let detail {
                    headerCard(detail)
                    kpiGrid(detail)
                    monthlyActivityCard(detail)
                    membersCard(detail)
                } else if isLoading {
                    VStack(spacing: 12) {
                        ProgressView("Loading group \(inviteCode)...")
                        Text("Code \(inviteCode)")
                            .font(.caption.monospaced())
                            .foregroundStyle(BlinkColors.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 48)
                } else {
                    VStack(spacing: 12) {
                        Text("Group unavailable")
                            .font(.headline)
                            .foregroundStyle(BlinkColors.textPrimary)
                        Text(errorMessage ?? "Could not load details for \(inviteCode).")
                            .font(.subheadline)
                            .foregroundStyle(BlinkColors.errorRed)
                            .multilineTextAlignment(.center)
                        Button("Retry") {
                            Task { await loadDetail() }
                        }
                        .buttonStyle(BlinkSecondaryButtonStyle())
                    }
                    .frame(maxWidth: .infinity)
                    .blinkCard()
                }
            }
            .padding(16)
        }
        .background(BlinkDashboardBackdrop())
        .toolbar(.visible, for: .navigationBar)
        .navigationTitle(detail?.groupName ?? inviteCode)
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await loadDetail()
        }
        .task {
            await loadDetail()
        }
    }

    private func headerCard(_ detail: InviteGroupDetailResponse) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(detail.groupName)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(BlinkColors.textPrimary)
                    HStack(spacing: 8) {
                        Text(detail.code)
                            .font(.caption.weight(.bold).monospaced())
                            .foregroundStyle(BlinkColors.brandPrimaryDark)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(BlinkColors.brandPrimaryContainer)
                            .clipShape(Capsule())

                        Text("Expires \(detail.expiresAt)")
                            .font(.caption)
                            .foregroundStyle(BlinkColors.textSecondary)
                    }
                }

                Spacer()

                Text(detail.active ? "Active" : "Paused")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(detail.active ? BlinkColors.successContainer : BlinkColors.errorContainer)
                    .foregroundStyle(detail.active ? BlinkColors.successGreen : BlinkColors.errorRed)
                    .clipShape(Capsule())
            }

            if !detail.description.isEmpty {
                Text(detail.description)
                    .font(.subheadline)
                    .foregroundStyle(BlinkColors.textSecondary)
            }

            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = detail.code
                    BlinkHaptics.impact(.light)
                    isFeedbackError = false
                    feedbackBanner = "Copied invite code: \(detail.code)"
                } label: {
                    Label("Copy Code", systemImage: "doc.on.doc")
                }
                .buttonStyle(BlinkSecondaryButtonStyle(expands: true))

                Button {
                    Task { await toggleStatus() }
                } label: {
                    if isUpdatingStatus {
                        ProgressView()
                    } else {
                        Label(
                            detail.active ? "Pause Code" : "Resume Code",
                            systemImage: detail.active ? "pause.circle" : "play.circle"
                        )
                    }
                }
                .buttonStyle(
                    BlinkSecondaryButtonStyle(
                        tint: detail.active ? BlinkColors.errorRed : BlinkColors.successGreen,
                        expands: true
                    )
                )
                .disabled(isUpdatingStatus)
            }

            Button {
                BlinkHaptics.impact(.medium)
                let targetCode = detail.code
                dismiss()
                onBroadcastToGroup(targetCode)
            } label: {
                Label("Broadcast Alert to This Group", systemImage: "dot.radiowaves.left.and.right")
            }
            .buttonStyle(BlinkPrimaryButtonStyle())

            if let feedbackBanner {
                Text(feedbackBanner)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(isFeedbackError ? BlinkColors.errorRed : BlinkColors.successGreen)
            }
        }
        .blinkCard()
    }

    private func kpiGrid(_ detail: InviteGroupDetailResponse) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            kpiTile(title: "Seats Used", value: "\(detail.uses)/\(detail.maxUses)", icon: "person.2.fill")
            kpiTile(title: "Active ESP32s", value: "\(detail.activeEsp32Count)", icon: "cpu.fill")
            kpiTile(title: "Broadcasts Sent", value: "\(detail.broadcastsSent)", icon: "paperplane.fill")
            kpiTile(title: "Avg Open Rate", value: "\(detail.averageOpenRatePercent)%", icon: "eye.fill")
        }
    }

    private func kpiTile(title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(BlinkColors.brandPrimary)
            Text(value)
                .font(.title3.weight(.heavy))
                .foregroundStyle(BlinkColors.textPrimary)
            Text(title)
                .font(.caption)
                .foregroundStyle(BlinkColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .blinkCard(padding: 12)
    }

    private func monthlyActivityCard(_ detail: InviteGroupDetailResponse) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Group Activity Over Time")
                .font(.headline)
                .foregroundStyle(BlinkColors.textPrimary)
            Text("Monthly broadcasts & alert opens for \(detail.groupName)")
                .font(.caption)
                .foregroundStyle(BlinkColors.textSecondary)

            BlinkMonthlyBarChartView(
                data: detail.monthlyActivity,
                barLabel: "Group Broadcasts",
                lineLabel: "Alert Opens"
            )
            .padding(.top, 4)
        }
        .blinkCard()
    }

    private func membersCard(_ detail: InviteGroupDetailResponse) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Members in This Group (\(detail.members.count))")
                .font(.headline)
                .foregroundStyle(BlinkColors.textPrimary)

            if detail.members.isEmpty {
                Text("No fans have redeemed this invite code yet.")
                    .font(.caption)
                    .foregroundStyle(BlinkColors.textSecondary)
                    .padding(.vertical, 6)
            } else {
                ForEach(Array(detail.members.enumerated()), id: \.element.id) { index, member in
                    memberRow(member)
                    if index < detail.members.count - 1 {
                        Divider()
                    }
                }
            }
        }
        .blinkCard()
    }

    private func memberRow(_ member: InviteGroupMember) -> some View {
        let openPct: Int = member.alertsReceived > 0
            ? min(100, max(0, (member.alertsOpened * 100) / member.alertsReceived))
            : 0
        let trimmedActive = member.lastActiveAt?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let activePart = trimmedActive.isEmpty ? "" : " • Active \(trimmedActive)"
        let hardwareText: String = member.hasEsp32Connected
            ? "Hardware: \(member.esp32Name ?? "ESP32 Blink Node") (\(member.esp32MacAddress ?? "Paired"))"
            : "Hardware: App-only alerts (no ESP32 paired)"

        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(member.displayName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(BlinkColors.textPrimary)
                    Text(member.email)
                        .font(.caption)
                        .foregroundStyle(BlinkColors.textSecondary)
                }

                Spacer()

                Text(member.hasEsp32Connected ? "ESP32 Connected" : "No ESP32")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(member.hasEsp32Connected ? BlinkColors.successContainer : BlinkColors.brandAccentContainer)
                    .foregroundStyle(member.hasEsp32Connected ? BlinkColors.successGreen : BlinkColors.textSecondary)
                    .clipShape(Capsule())
            }

            Text(hardwareText)
                .font(.caption)
                .foregroundStyle(BlinkColors.textSecondary)

            Text("Alerts opened: \(member.alertsOpened)/\(member.alertsReceived) (\(openPct)%) • Joined \(member.joinedAt)\(activePart)")
                .font(.caption2)
                .foregroundStyle(BlinkColors.textSecondary.opacity(0.9))
        }
        .padding(.vertical, 4)
    }

    private func loadDetail() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            detail = try await ApiClient.shared.getInviteGroupDetail(code: inviteCode)
        } catch is CancellationError {
            return
        } catch {
            detail = nil
            errorMessage = error.localizedDescription
        }
    }

    private func toggleStatus() async {
        guard let current = detail else { return }
        isUpdatingStatus = true
        defer { isUpdatingStatus = false }
        do {
            let updated = try await ApiClient.shared.updateInviteCodeStatus(
                code: current.code,
                active: !current.active
            )
            detail = InviteGroupDetailResponse(
                code: updated.code,
                groupName: updated.groupName ?? current.groupName,
                description: updated.description ?? current.description,
                uses: updated.uses,
                maxUses: updated.maxUses,
                expiresAt: updated.expiresAt,
                active: updated.active,
                activeEsp32Count: updated.activeEsp32Count,
                broadcastsSent: updated.broadcastsSent,
                averageOpenRatePercent: current.averageOpenRatePercent,
                members: current.members,
                monthlyActivity: current.monthlyActivity
            )
            isFeedbackError = false
            feedbackBanner = "\(updated.code) \(updated.active ? "activated" : "paused")"
        } catch is CancellationError {
            return
        } catch {
            isFeedbackError = true
            feedbackBanner = error.localizedDescription
        }
    }
}
