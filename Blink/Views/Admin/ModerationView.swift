import SwiftUI

struct ModerationView: View {
    @State private var items: [ModerationItem] = []
    @State private var isLoading = false
    @State private var statusBanner: String?
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                BlinkHeroBanner(
                    kind: .moderation,
                    title: "Platform Moderation",
                    subtitle: "Review flagged broadcasts and take immediate action"
                )

                if let statusBanner {
                    Text(statusBanner)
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

                if isLoading && items.isEmpty {
                    ProgressView("Loading moderation queue...")
                        .padding(.top, 24)
                } else if items.isEmpty {
                    Text("Moderation queue is clear!")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(BlinkColors.textSecondary)
                        .padding(.top, 24)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(items) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(item.title)
                                    .font(.headline)
                                    .foregroundStyle(BlinkColors.textPrimary)

                                Text("Creator: \(item.artistName)")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(BlinkColors.brandPrimary)

                                Text(item.reason)
                                    .font(.subheadline)
                                    .foregroundStyle(BlinkColors.textSecondary)

                                Text("Reported: \(item.reportedAt)")
                                    .font(.caption)
                                    .foregroundStyle(BlinkColors.textSecondary.opacity(0.8))

                                HStack(spacing: 10) {
                                    Button("Dismiss") {
                                        Task { await submitAction(item: item, action: "DISMISS") }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.textSecondary))

                                    Button("Remove Content") {
                                        Task { await submitAction(item: item, action: "REMOVE") }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.errorRed))
                                }
                                .padding(.top, 4)
                            }
                            .blinkCard()
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(BlinkColors.surfaceBg)
        .refreshable {
            await loadModeration()
        }
        .task {
            await loadModeration()
        }
    }

    private func loadModeration() async {
        isLoading = true
        defer { isLoading = false }
        do {
            items = try await ApiClient.shared.getModerationQueue()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func submitAction(item: ModerationItem, action: String) async {
        errorMessage = nil
        do {
            _ = try await ApiClient.shared.submitModerationAction(itemId: item.itemId, action: action)
            items.removeAll { $0.itemId == item.itemId }
            statusBanner = action == "REMOVE"
                ? "Removed \"\(item.title)\""
                : "Dismissed report for \"\(item.title)\""
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
