import SwiftUI
import UIKit

struct InviteCodesView: View {
    @State private var codes: [InviteCodeResponse] = []
    @State private var maxUsesText = ""
    @State private var isLoading = false
    @State private var isGenerating = false
    @State private var copiedBanner: String?
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                BlinkHeroBanner(
                    kind: .invites,
                    title: "Invite Codes",
                    subtitle: "Create fan codes — tap any code below to copy"
                )
                .blinkEntrance(delay: 0.02)

                HStack(spacing: 10) {
                    TextField("Max uses (default 50)", text: $maxUsesText)
                        .keyboardType(.numberPad)
                        .blinkInputField()

                    Button {
                        Task { await generateCode() }
                    } label: {
                        Text(isGenerating ? "..." : "Generate")
                    }
                    .buttonStyle(BlinkPrimaryButtonStyle())
                    .frame(width: 120)
                    .disabled(isGenerating)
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
                    ProgressView("Loading invite codes...")
                        .padding(.top, 24)
                } else if codes.isEmpty {
                    Text("No invite codes yet. Tap \"Generate Code\" above to create one.")
                        .font(.subheadline)
                        .foregroundStyle(BlinkColors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 24)
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(codes) { item in
                            Button {
                                UIPasteboard.general.string = item.code
                                BlinkHaptics.impact(.light)
                                copiedBanner = "Copied \(item.code) to clipboard"
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 8) {
                                            Text(item.code)
                                                .font(.headline.monospaced())
                                                .foregroundStyle(BlinkColors.textPrimary)
                                            Text(item.active ? "Active" : "Inactive")
                                                .font(.caption2.weight(.bold))
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 3)
                                                .background(item.active ? BlinkColors.successContainer : BlinkColors.errorContainer)
                                                .foregroundStyle(item.active ? BlinkColors.successGreen : BlinkColors.errorRed)
                                                .clipShape(Capsule())
                                        }
                                        Text("Uses: \(item.uses)/\(item.maxUses) • Expires: \(item.expiresAt)")
                                            .font(.caption)
                                            .foregroundStyle(BlinkColors.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "doc.on.doc")
                                        .foregroundStyle(BlinkColors.brandPrimary)
                                }
                                .blinkCard(padding: 14)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(BlinkDashboardBackdrop())
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: codes.map(\.code))
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: copiedBanner)
        .refreshable {
            await loadCodes()
        }
        .task {
            await loadCodes()
        }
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

        isGenerating = true
        errorMessage = nil
        defer { isGenerating = false }

        do {
            let created = try await ApiClient.shared.createInviteCode(maxUses: maxUses)
            codes.insert(created, at: 0)
            maxUsesText = ""
            copiedBanner = "Created new code \(created.code)"
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
