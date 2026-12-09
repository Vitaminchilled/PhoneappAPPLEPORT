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

                HStack(spacing: 10) {
                    TextField("Max uses (default 50)", text: $maxUsesText)
                        .keyboardType(.numberPad)
                        .blinkInputField()

                    Button {
                        Task { await generateCode() }
                    } label: {
                        Text(isGenerating ? "..." : "Generate Code")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)
                            .background(BlinkColors.brandPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .disabled(isGenerating)
                }
                .blinkCard(padding: 12)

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
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(codes) { item in
                            Button {
                                UIPasteboard.general.string = item.code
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
        .background(BlinkColors.surfaceBg)
        .refreshable {
            await loadCodes()
        }
        .task {
            await loadCodes()
        }
    }

    private func loadCodes() async {
        isLoading = true
        defer { isLoading = false }
        do {
            codes = try await ApiClient.shared.getInviteCodes()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func generateCode() async {
        isGenerating = true
        errorMessage = nil
        defer { isGenerating = false }

        let maxUses = Int(maxUsesText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 50
        do {
            let created = try await ApiClient.shared.createInviteCode(maxUses: max(1, maxUses))
            codes.insert(created, at: 0)
            maxUsesText = ""
            copiedBanner = "Created new code \(created.code)"
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
