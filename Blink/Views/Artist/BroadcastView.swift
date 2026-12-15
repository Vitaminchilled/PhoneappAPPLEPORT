import SwiftUI

struct BroadcastView: View {
    private enum AudienceSelection: Hashable {
        case loading(String)
        case unresolved(String)
        case global
        case group(String)
    }

    var prefillInviteCode: String? = nil
    var prefillRequestId: UUID = UUID()

    @State private var title = ""
    @State private var message = ""
    @State private var linkUrl = ""
    @State private var linkLabel = ""
    @State private var ledMode: LedMode = .blink
    @State private var inviteGroups: [InviteCodeResponse] = []
    @State private var selectedAudience: AudienceSelection = .global
    @State private var consumedPrefillRequestId: UUID? = nil
    @State private var groupsLoadWarning: String? = nil
    @State private var isSending = false
    @State private var statusMessage: String?
    @State private var isError = false
    @State private var errorShakeCount = 0

    private var isLoadingPrefill: Bool {
        if case .loading = selectedAudience { return true }
        return false
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                BlinkHeroBanner(
                    kind: .broadcast,
                    title: "Broadcast Alert",
                    subtitle: "Send global or group-targeted alerts & trigger fan ESP32 Blink LEDs"
                )
                .blinkEntrance(delay: 0.02)

                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Target Audience")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(BlinkColors.textSecondary)

                        Picker("Target Audience", selection: $selectedAudience) {
                            if case .loading(let code) = selectedAudience {
                                Text("Loading group \(code)...").tag(AudienceSelection.loading(code))
                            }
                            if case .unresolved(let code) = selectedAudience {
                                Text("Target group \(code) unavailable — select audience")
                                    .tag(AudienceSelection.unresolved(code))
                            }
                            Text("All Subscribers (Global)").tag(AudienceSelection.global)
                            ForEach(inviteGroups) { group in
                                let name = group.groupName ?? group.code
                                Text("\(name) (\(group.code) • \(group.uses) members)")
                                    .tag(AudienceSelection.group(group.code))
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

                        Text(audienceHintText)
                            .font(.caption)
                            .foregroundStyle(audienceHintColor)
                    }

                    TextField("Alert title", text: $title)
                        .blinkInputField()

                    TextField("Message to your fans...", text: $message, axis: .vertical)
                        .lineLimit(3...6)
                        .blinkInputField()

                    TextField("Optional link URL (https://...)", text: $linkUrl)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .blinkInputField()

                    TextField("Optional link button label", text: $linkLabel)
                        .blinkInputField()

                    VStack(alignment: .leading, spacing: 6) {
                        Text("ESP32 LED Mode")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(BlinkColors.textSecondary)

                        Picker("ESP32 LED Mode", selection: $ledMode) {
                            ForEach(LedMode.allCases) { mode in
                                Text(mode.label).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding(.top, 4)

                    Button {
                        Task { await sendBroadcast() }
                    } label: {
                        if isSending {
                            ProgressView().tint(.white)
                        } else {
                            Label("Send Broadcast", systemImage: "paperplane.fill")
                        }
                    }
                    .buttonStyle(BlinkPrimaryButtonStyle())
                    .disabled(isSending || isLoadingPrefill)
                    .padding(.top, 6)

                    if let statusMessage {
                        Text(statusMessage)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(isError ? BlinkColors.errorRed : BlinkColors.successGreen)
                    }
                }
                .blinkCard()
                .blinkShake(trigger: errorShakeCount)
                .blinkEntrance(delay: 0.10)
            }
            .padding(16)
        }
        .background(BlinkDashboardBackdrop())
        .animation(.spring(response: 0.35, dampingFraction: 0.78), value: statusMessage)
        .task(id: prefillRequestId) {
            let shouldApplyPrefill = consumedPrefillRequestId != prefillRequestId
            consumedPrefillRequestId = prefillRequestId
            await loadInviteGroups(targetPrefill: shouldApplyPrefill ? prefillInviteCode : nil)
        }
    }

    private var audienceHintText: String {
        switch selectedAudience {
        case .loading(let code):
            return "Loading target group \(code)..."
        case .unresolved(let code):
            return "Target group \(code) unavailable — select an audience to send"
        case .global:
            if let groupsLoadWarning {
                return groupsLoadWarning
            }
            return "Delivering globally to all subscribers"
        case .group(let code):
            if let group = inviteGroups.first(where: { $0.code.caseInsensitiveCompare(code) == .orderedSame }) {
                let name = group.groupName ?? group.code
                return "Targeted to \(name) (\(group.code)) — \(group.uses) members, \(group.activeEsp32Count) ESP32s"
            }
            return "Targeted to group \(code)"
        }
    }

    private var audienceHintColor: Color {
        switch selectedAudience {
        case .unresolved:
            return BlinkColors.errorRed
        case .global:
            return groupsLoadWarning != nil ? BlinkColors.errorRed : BlinkColors.textSecondary
        case .group:
            return BlinkColors.brandPrimaryDark
        default:
            return BlinkColors.textSecondary
        }
    }

    private func loadInviteGroups(targetPrefill: String?) async {
        let cleanedTarget = targetPrefill?.trimmingCharacters(in: .whitespacesAndNewlines)
        let activePrefill = (cleanedTarget?.isEmpty == false) ? cleanedTarget : nil
        if let activePrefill {
            groupsLoadWarning = nil
            selectedAudience = .loading(activePrefill)
        }

        do {
            let loaded = try await ApiClient.shared.getInviteCodes()
            inviteGroups = loaded
            groupsLoadWarning = nil

            if let activePrefill {
                if let matched = loaded.first(where: { $0.code.caseInsensitiveCompare(activePrefill) == .orderedSame }) {
                    selectedAudience = .group(matched.code)
                } else {
                    selectedAudience = .unresolved(activePrefill)
                    isError = true
                    statusMessage = "Target group \(activePrefill) was not found — select an audience before sending"
                }
            } else if case .group(let currentCode) = selectedAudience,
                      !loaded.contains(where: { $0.code.caseInsensitiveCompare(currentCode) == .orderedSame }) {
                selectedAudience = .global
            }
        } catch is CancellationError {
            return
        } catch {
            if let activePrefill {
                selectedAudience = .unresolved(activePrefill)
                isError = true
                statusMessage = "Could not load invite group \(activePrefill) — select an audience before sending"
            } else {
                groupsLoadWarning = "Could not load invite groups — only Global broadcast is available"
            }
        }
    }

    private func sendBroadcast() async {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty, !trimmedMessage.isEmpty else {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                isError = true
                statusMessage = "Title and message are required."
                errorShakeCount += 1
            }
            return
        }

        let targetCode: String?
        let selectedGroup: InviteCodeResponse?
        switch selectedAudience {
        case .loading(let code):
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                isError = true
                statusMessage = "Loading target group \(code) — please wait."
                errorShakeCount += 1
            }
            return
        case .unresolved(let code):
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                isError = true
                statusMessage = "Select a target audience before sending (group \(code) unavailable)."
                errorShakeCount += 1
            }
            return
        case .global:
            targetCode = nil
            selectedGroup = nil
        case .group(let code):
            targetCode = code
            selectedGroup = inviteGroups.first(where: { $0.code.caseInsensitiveCompare(code) == .orderedSame })
        }

        let trimmedUrl = linkUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedLabel = linkLabel.trimmingCharacters(in: .whitespacesAndNewlines)

        if !trimmedUrl.isEmpty {
            guard let parsed = URL(string: trimmedUrl),
                  let scheme = parsed.scheme?.lowercased(),
                  (scheme == "http" || scheme == "https"),
                  parsed.host != nil else {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                    isError = true
                    statusMessage = "Link URL must be a valid http:// or https:// address."
                    errorShakeCount += 1
                }
                return
            }
        }

        isSending = true
        statusMessage = nil
        defer { isSending = false }

        let req = BroadcastRequest(
            title: trimmedTitle,
            message: trimmedMessage,
            linkUrl: trimmedUrl.isEmpty ? nil : trimmedUrl,
            linkLabel: trimmedLabel.isEmpty ? nil : trimmedLabel,
            ledMode: ledMode.rawValue,
            targetInviteCode: targetCode
        )

        do {
            let res = try await ApiClient.shared.broadcastNotification(req)
            isError = false
            let resolvedCode = res.targetInviteCode ?? targetCode
            let resolvedName = res.targetGroupName ?? selectedGroup?.groupName ?? resolvedCode
            if let resolvedCode, !resolvedCode.isEmpty, let resolvedName {
                statusMessage = "Broadcast #\(res.broadcastId) sent to \(resolvedName) (\(resolvedCode)) — \(res.recipientCount) fans (\(req.ledMode))"
            } else {
                statusMessage = "Broadcast #\(res.broadcastId) sent to \(res.recipientCount) fans (\(req.ledMode))"
            }
            title = ""
            message = ""
            linkUrl = ""
            linkLabel = ""
        } catch is CancellationError {
            return
        } catch {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                isError = true
                statusMessage = error.localizedDescription
                errorShakeCount += 1
            }
        }
    }
}
