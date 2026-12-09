import SwiftUI

struct ArtistVerificationView: View {
    @State private var queue: [ArtistVerificationItem] = []
    @State private var isLoading = false
    @State private var statusBanner: String?
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                BlinkHeroBanner(
                    kind: .verify,
                    title: "Creator Verification",
                    subtitle: "Approve or revoke creator broadcast accounts"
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

                if isLoading && queue.isEmpty {
                    ProgressView("Loading verification queue...")
                        .padding(.top, 24)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(queue) { artist in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(artist.stageName)
                                        .font(.headline)
                                        .foregroundStyle(BlinkColors.textPrimary)
                                    Spacer()
                                    statusPill(artist.status)
                                }

                                Text(artist.email)
                                    .font(.subheadline)
                                    .foregroundStyle(BlinkColors.textSecondary)

                                Text("Submitted: \(artist.submittedAt)")
                                    .font(.caption)
                                    .foregroundStyle(BlinkColors.textSecondary.opacity(0.8))

                                HStack(spacing: 10) {
                                    Button("Approve") {
                                        Task { await verify(artist: artist, approved: true) }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.successGreen))

                                    Button("Revoke") {
                                        Task { await verify(artist: artist, approved: false) }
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
            await loadQueue()
        }
        .task {
            await loadQueue()
        }
    }

    private func statusPill(_ status: String) -> some View {
        let upper = status.uppercased()
        let bg: Color
        let fg: Color
        switch upper {
        case "APPROVED":
            bg = BlinkColors.successContainer
            fg = BlinkColors.successGreen
        case "REVOKED":
            bg = BlinkColors.errorContainer
            fg = BlinkColors.errorRed
        default:
            bg = BlinkColors.brandPrimaryContainer
            fg = BlinkColors.brandPrimary
        }

        return Text(upper)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(bg)
            .foregroundStyle(fg)
            .clipShape(Capsule())
    }

    private func loadQueue() async {
        isLoading = true
        defer { isLoading = false }
        do {
            queue = try await ApiClient.shared.getArtistVerificationQueue()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func verify(artist: ArtistVerificationItem, approved: Bool) async {
        errorMessage = nil
        do {
            let updated = try await ApiClient.shared.verifyArtist(artistId: artist.artistId, approved: approved)
            if let idx = queue.firstIndex(where: { $0.artistId == artist.artistId }) {
                queue[idx] = updated
            }
            statusBanner = "\(updated.stageName) marked \(updated.status)"
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
