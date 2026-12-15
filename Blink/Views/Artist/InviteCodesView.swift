import SwiftUI
import UIKit

struct InviteCodesView: View {
    var onBroadcastToGroup: (String) -> Void = { _ in }

    @State private var codes: [InviteCodeResponse] = []
    @State private var groupNameText = ""
    @State private var groupDescriptionText = ""
    @State private var maxUsesText = ""
    @State private var isLoading = false
    @State private var isGenerating = false
    @State private var copiedBanner: String?
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    BlinkHeroBanner(
                        kind: .invites,
                        title: "Invite Groups",
                        subtitle: "Create fan groups — tap a group to inspect members, activity & broadcast"
                    )
                    .blinkEntrance(delay: 0.02)

                    VStack(alignment: .leading, spacing: 10) {
                        TextField("Group name (e.g. VIP Backstage)", text: $groupNameText)
                            .blinkInputField()

                        TextField("Description (optional)", text: $groupDescriptionText)
                            .blinkInputField()

                        HStack(spacing: 10) {
                            TextField("Max uses (default 50)", text: $maxUsesText)
                                .keyboardType(.numberPad)
                                .blinkInputField()

                            Button {
                                Task { await generateCode() }
                            } label: {
                                Text(isGenerating ? "..." : "Create")
                            }
                            .buttonStyle(BlinkPrimaryButtonStyle())
                            .frame(width: 112)
                            .disabled(isGenerating)
                        }
                    }
                    .blinkCard(padding: 12)
                    .blinkEntrance(delay: 0.08)

                    if let copiedBanner {
                        Text(copiedBanner)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(BlinkColors.successGreen)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(BlinkColors.errorRed)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if isLoading && codes.isEmpty {
                        ProgressView("Loading invite groups...")
                            .padding(.top, 24)
                    } else if codes.isEmpty {
                        Text("No invite groups yet. Create one above to invite fans.")
                            .font(.subheadline)
                            .foregroundStyle(BlinkColors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.top, 24)
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(codes) { item in
                                groupCard(item)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(BlinkDashboardBackdrop())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { code in
                InviteGroupDetailView(
                    inviteCode: code,
                    onBroadcastToGroup: onBroadcastToGroup
                )
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: codes.map(\.code))
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: copiedBanner)
            .refreshable {
                await loadCodes()
            }
            .task {
                await loadCodes()
            }
            .onAppear {
                if !codes.isEmpty {
                    Task { await loadCodes() }
                }
            }
        }
    }

    private func groupCard(_ item: InviteCodeResponse) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            NavigationLink(value: item.code) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(item.groupName ?? item.code)
                            .font(.headline)
                            .foregroundStyle(BlinkColors.textPrimary)
                            .lineLimit(1)
                        Spacer()
                        Text(item.active ? "Active" : "Paused")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(item.active ? BlinkColors.successContainer : BlinkColors.errorContainer)
                            .foregroundStyle(item.active ? BlinkColors.successGreen : BlinkColors.errorRed)
                            .clipShape(Capsule())
                    }

                    Text(item.description ?? "Tap to view members and group activity")
                        .font(.caption)
                        .foregroundStyle(BlinkColors.textSecondary)
                        .multilineTextAlignment(.leading)

                    Text("Members: \(item.uses)/\(item.maxUses)  •  ESP32s: \(item.activeEsp32Count)  •  Broadcasts: \(item.broadcastsSent)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(BlinkColors.textPrimary)

                    HStack {
                        Text("Expires \(item.expiresAt) • View members & details")
                            .font(.caption2)
                            .foregroundStyle(BlinkColors.brandPrimaryDark)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(BlinkColors.brandPrimary)
                    }
                }
            }
            .buttonStyle(.plain)

            Divider()

            HStack {
                Text(item.code)
                    .font(.caption.weight(.bold).monospaced())
                    .foregroundStyle(BlinkColors.brandPrimaryDark)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(BlinkColors.brandPrimaryContainer)
                    .clipShape(Capsule())

                Spacer()

                Button {
                    UIPasteboard.general.string = item.code
                    BlinkHaptics.impact(.light)
                    copiedBanner = "Copied invite code: \(item.code)"
                } label: {
                    Label("Copy Code", systemImage: "doc.on.doc")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(BlinkSecondaryButtonStyle())
            }
        }
        .blinkCard(padding: 14)
    }

    private func loadCodes() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            codes = try await ApiClient.shared.getInviteCodes()
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func generateCode() async {
        let trimmedUses = maxUsesText.trimmingCharacters(in: .whitespacesAndNewlines)
        let maxUses: Int
        if trimmedUses.isEmpty {
            maxUses = 50
        } else if let parsed = Int(trimmedUses), parsed >= 1 {
            maxUses = parsed
        } else {
            errorMessage = "Max uses must be a whole number of at least 1."
            return
        }

        let trimmedName = groupNameText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedDesc = groupDescriptionText.trimmingCharacters(in: .whitespacesAndNewlines)

        isGenerating = true
        errorMessage = nil
        defer { isGenerating = false }

        do {
            let created = try await ApiClient.shared.createInviteCode(
                maxUses: maxUses,
                groupName: trimmedName.isEmpty ? nil : trimmedName,
                description: trimmedDesc.isEmpty ? nil : trimmedDesc
            )
            codes.insert(created, at: 0)
            groupNameText = ""
            groupDescriptionText = ""
            maxUsesText = ""
            let label = created.groupName ?? created.code
            copiedBanner = "Created group \"\(label)\" (\(created.code))"
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
