import SwiftUI

struct SubscriptionsView: View {
    @State private var artists: [ArtistSummary] = []
    @State private var isLoading = false
    @State private var showJoinSheet = false
    @State private var inviteCodeInput = ""
    @State private var feedbackMessage: String?
    @State private var isError = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    BlinkHeroBanner(
                        kind: .artists,
                        title: "My Artists",
                        subtitle: "Join with an invite code to sync creator broadcasts"
                    )

                    Button {
                        inviteCodeInput = ""
                        showJoinSheet = true
                    } label: {
                        Label("Join with Invite Code", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(BlinkPrimaryButtonStyle())

                    Text("Demo codes: SOLAR-2026 • LUNA-VIP • KAI-LIVE • AURORA-99")
                        .font(.caption)
                        .foregroundStyle(BlinkColors.textSecondary)
                }

                if let feedbackMessage {
                    Text(feedbackMessage)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(isError ? BlinkColors.errorRed : BlinkColors.successGreen)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if isLoading && artists.isEmpty {
                    ProgressView("Loading subscriptions...")
                        .padding(.top, 24)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(artists) { artist in
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(BlinkColors.brandPrimaryContainer)
                                        .frame(width: 44, height: 44)
                                    Image(systemName: "music.note")
                                        .foregroundStyle(BlinkColors.brandPrimary)
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(artist.stageName)
                                        .font(.headline)
                                        .foregroundStyle(BlinkColors.textPrimary)
                                    if let bio = artist.bio, !bio.isEmpty {
                                        Text(bio)
                                            .font(.caption)
                                            .foregroundStyle(BlinkColors.textSecondary)
                                    }
                                    Text("Subscribed since \(artist.subscribedAt)")
                                        .font(.caption2)
                                        .foregroundStyle(BlinkColors.textSecondary.opacity(0.8))
                                }

                                Spacer()

                                Button(role: .destructive) {
                                    Task { await unsubscribe(artist) }
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.subheadline)
                                        .foregroundStyle(BlinkColors.errorRed)
                                }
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
            await loadSubscriptions()
        }
        .task {
            await loadSubscriptions()
        }
        .sheet(isPresented: $showJoinSheet) {
            NavigationStack {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Enter an artist's Blink invite code to start receiving live LED alerts.")
                        .font(.subheadline)
                        .foregroundStyle(BlinkColors.textSecondary)

                    TextField("e.g. SOLAR-2026", text: $inviteCodeInput)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .blinkInputField()

                    Button("Join Artist") {
                        Task { await joinWithCode() }
                    }
                    .buttonStyle(BlinkPrimaryButtonStyle())

                    Spacer()
                }
                .padding(20)
                .background(BlinkColors.surfaceBg.ignoresSafeArea())
                .navigationTitle("Join an Artist")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { showJoinSheet = false }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    private func loadSubscriptions() async {
        isLoading = true
        defer { isLoading = false }
        do {
            artists = try await ApiClient.shared.getSubscriptions()
        } catch {
            isError = true
            feedbackMessage = error.localizedDescription
        }
    }

    private func joinWithCode() async {
        let code = inviteCodeInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else { return }

        do {
            let res = try await ApiClient.shared.joinWithInviteCode(code)
            isError = false
            feedbackMessage = res.message
            showJoinSheet = false
            await loadSubscriptions()
        } catch {
            isError = true
            feedbackMessage = error.localizedDescription
            showJoinSheet = false
        }
    }

    private func unsubscribe(_ artist: ArtistSummary) async {
        do {
            _ = try await ApiClient.shared.unsubscribe(artistId: artist.artistId)
            artists.removeAll { $0.artistId == artist.artistId }
            isError = false
            feedbackMessage = "Unsubscribed from \(artist.stageName)."
        } catch {
            isError = true
            feedbackMessage = error.localizedDescription
        }
    }
}
