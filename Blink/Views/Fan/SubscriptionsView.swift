import SwiftUI

struct SubscriptionsView: View {
    @State private var artists: [ArtistSummary] = []
    @State private var isLoading = false
    @State private var showJoinSheet = false
    @State private var inviteCodeInput = ""
    @State private var isJoining = false
    @State private var sheetError: String?
    @State private var unsubscribingIds: Set<Int> = []
    @State private var detailArtist: ArtistSummary?
    @State private var pendingUnsubscribeArtist: ArtistSummary?
    @State private var feedbackMessage: String?
    @State private var isError = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    BlinkHeroBanner(
                        kind: .artists,
                        title: "My Artists",
                        subtitle: "Join an artist's invite group to unlock targeted Blink broadcasts"
                    )
                    .blinkEntrance(delay: 0.02)

                    Button {
                        inviteCodeInput = ""
                        sheetError = nil
                        showJoinSheet = true
                    } label: {
                        Label("Join with Invite Code", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(BlinkPrimaryButtonStyle())

                    Text("Tap a subscription for group details or tap trash/hold to leave • Demo codes: BLINK-EARLY • SYNTH-CREW • SOLAR-2026 • LUNA-VIP • KAI-LIVE • AURORA-99 • KODA-2026")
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
                } else if artists.isEmpty {
                    Text("You aren't subscribed to any artists yet. Tap \"Join with Invite Code\" above to add one.")
                        .font(.subheadline)
                        .foregroundStyle(BlinkColors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 24)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(artists) { artist in
                            subscriptionCard(artist)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(BlinkDashboardBackdrop())
        .animation(.spring(response: 0.36, dampingFraction: 0.8), value: artists.map(\.artistId))
        .refreshable {
            await loadSubscriptions()
        }
        .task {
            await loadSubscriptions()
        }
        .sheet(item: $detailArtist) { artist in
            membershipDetailSheet(artist)
                .presentationDetents([.medium])
        }
        .confirmationDialog(
            pendingUnsubscribeArtist.map { "Unsubscribe from \($0.stageName)?" } ?? "Unsubscribe",
            isPresented: Binding(
                get: { pendingUnsubscribeArtist != nil },
                set: { if !$0 { pendingUnsubscribeArtist = nil } }
            ),
            titleVisibility: .visible,
            presenting: pendingUnsubscribeArtist
        ) { artist in
            Button("Unsubscribe", role: .destructive) {
                pendingUnsubscribeArtist = nil
                Task { await unsubscribe(artist) }
            }
            Button("Cancel", role: .cancel) {
                pendingUnsubscribeArtist = nil
            }
        } message: { artist in
            Text("Stop following \(artist.stageName) and leave their invite groups?")
        }
        .sheet(isPresented: $showJoinSheet) {
            NavigationStack {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Enter an artist's Blink invite code to join their group and start receiving live LED alerts.")
                        .font(.subheadline)
                        .foregroundStyle(BlinkColors.textSecondary)

                    TextField("e.g. SOLAR-2026 or BLINK-EARLY", text: $inviteCodeInput)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .blinkInputField()

                    if let sheetError {
                        Text(sheetError)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(BlinkColors.errorRed)
                    }

                    Button {
                        Task { await joinWithCode() }
                    } label: {
                        if isJoining {
                            ProgressView().tint(.white)
                        } else {
                            Text("Join Artist")
                        }
                    }
                    .buttonStyle(BlinkPrimaryButtonStyle())
                    .disabled(inviteCodeInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isJoining)

                    Spacer()
                }
                .padding(20)
                .background(BlinkDashboardBackdrop())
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

    private func subscriptionCard(_ artist: ArtistSummary) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(BlinkColors.brandPrimaryContainer)
                        .frame(width: 44, height: 44)
                    if let picStr = artist.profilePicture,
                       let picUrl = URL(string: picStr),
                       let scheme = picUrl.scheme?.lowercased(),
                       scheme == "http" || scheme == "https" {
                        AsyncImage(url: picUrl) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Image(systemName: "music.note")
                                .foregroundStyle(BlinkColors.brandPrimary)
                        }
                        .frame(width: 44, height: 44)
                        .clipShape(Circle())
                    } else {
                        Image(systemName: "music.note")
                            .foregroundStyle(BlinkColors.brandPrimary)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(artist.stageName)
                        .font(.headline)
                        .foregroundStyle(BlinkColors.textPrimary)
                    if let bio = artist.bio, !bio.isEmpty {
                        Text(bio)
                            .font(.caption)
                            .foregroundStyle(BlinkColors.textSecondary)
                    }
                    Text("Since \(artist.subscribedAt)")
                        .font(.caption2)
                        .foregroundStyle(BlinkColors.textSecondary.opacity(0.8))
                }

                Spacer()

                Button(role: .destructive) {
                    pendingUnsubscribeArtist = artist
                } label: {
                    Image(systemName: "trash")
                        .font(.subheadline)
                        .foregroundStyle(BlinkColors.errorRed)
                }
                .disabled(unsubscribingIds.contains(artist.artistId))
            }

            Text(groupBadgeLabel(for: artist))
                .font(.caption2.weight(.bold))
                .foregroundStyle(BlinkColors.brandPrimaryDark)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(BlinkColors.brandPrimaryContainer)
                .clipShape(Capsule())

            if let desc = artist.groupDescription, !desc.isEmpty {
                Text(desc)
                    .font(.caption)
                    .foregroundStyle(BlinkColors.textSecondary)
            }

            let membersPart = artist.groupMemberCount > 0 ? "\(artist.groupMemberCount) members  •  " : ""
            Text("\(membersPart)Tap for group details  •  Hold to leave")
                .font(.caption2)
                .foregroundStyle(BlinkColors.textSecondary.opacity(0.85))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .blinkCard()
        .contentShape(Rectangle())
        .onTapGesture {
            detailArtist = artist
        }
        .onLongPressGesture {
            if !unsubscribingIds.contains(artist.artistId) {
                pendingUnsubscribeArtist = artist
            }
        }
    }

    private func membershipDetailSheet(_ artist: ArtistSummary) -> some View {
        let groupName = artist.groupName ?? "General Subscribers"
        let inviteCode = artist.inviteCode ?? "Standard Subscription"
        let groupDesc = artist.groupDescription ?? "You receive official alerts and Blink LED triggers from \(artist.stageName)."

        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(artist.stageName)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(BlinkColors.textPrimary)
                        if let bio = artist.bio, !bio.isEmpty {
                            Text(bio)
                                .font(.subheadline)
                                .foregroundStyle(BlinkColors.textSecondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        detailRow(label: "Your Group", value: groupName)
                        detailRow(label: "Invite Code", value: inviteCode)
                        if artist.groupMemberCount > 0 {
                            detailRow(label: "Group Members", value: "\(artist.groupMemberCount)")
                        }
                        detailRow(label: "Joined", value: artist.subscribedAt)
                    }
                    .blinkCard(padding: 14)

                    Text(groupDesc)
                        .font(.subheadline)
                        .foregroundStyle(BlinkColors.textSecondary)

                    Button(role: .destructive) {
                        detailArtist = nil
                        pendingUnsubscribeArtist = artist
                    } label: {
                        Label("Unsubscribe from \(artist.stageName)", systemImage: "trash")
                    }
                    .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.errorRed, expands: true))
                }
                .padding(20)
            }
            .background(BlinkDashboardBackdrop())
            .navigationTitle("\(artist.stageName) • \(groupName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { detailArtist = nil }
                }
            }
        }
    }

    private func detailRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(BlinkColors.textSecondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(BlinkColors.textPrimary)
        }
    }

    private func groupBadgeLabel(for artist: ArtistSummary) -> String {
        let name = artist.groupName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let code = artist.inviteCode?.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanName = (name?.isEmpty == false) ? name : nil
        let cleanCode = (code?.isEmpty == false) ? code : nil
        switch (cleanName, cleanCode) {
        case let (g?, c?):
            return "Group: \(g) (\(c))"
        case let (g?, nil):
            return "Group: \(g)"
        case let (nil, c?):
            return "Invite Code: \(c)"
        case (nil, nil):
            return "General Fan Club"
        }
    }

    private func loadSubscriptions() async {
        isLoading = true
        if isError {
            feedbackMessage = nil
            isError = false
        }
        defer { isLoading = false }
        do {
            artists = try await ApiClient.shared.getSubscriptions()
        } catch is CancellationError {
            return
        } catch {
            isError = true
            feedbackMessage = error.localizedDescription
        }
    }

    private func joinWithCode() async {
        let code = inviteCodeInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else {
            sheetError = "Please enter an invite code."
            return
        }
        isJoining = true
        sheetError = nil
        defer { isJoining = false }

        do {
            let res = try await ApiClient.shared.joinWithInviteCode(code)
            isError = false
            feedbackMessage = res.message
            showJoinSheet = false
            await loadSubscriptions()
        } catch is CancellationError {
            return
        } catch {
            sheetError = error.localizedDescription
        }
    }

    private func unsubscribe(_ artist: ArtistSummary) async {
        guard unsubscribingIds.insert(artist.artistId).inserted else { return }
        defer { unsubscribingIds.remove(artist.artistId) }

        do {
            _ = try await ApiClient.shared.unsubscribe(artistId: artist.artistId)
            artists.removeAll { $0.artistId == artist.artistId }
            isError = false
            feedbackMessage = "Unsubscribed from \(artist.stageName)."
        } catch is CancellationError {
            return
        } catch {
            isError = true
            feedbackMessage = error.localizedDescription
        }
    }
}
