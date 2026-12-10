import SwiftUI

struct BroadcastView: View {
    @State private var title = ""
    @State private var message = ""
    @State private var linkUrl = ""
    @State private var linkLabel = ""
    @State private var ledMode: LedMode = .blink
    @State private var isSending = false
    @State private var statusMessage: String?
    @State private var isError = false
    @State private var errorShakeCount = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                BlinkHeroBanner(
                    kind: .broadcast,
                    title: "Broadcast Alert",
                    subtitle: "Send live messages & trigger fan ESP32 Blink LEDs instantly"
                )
                .blinkEntrance(delay: 0.02)

                VStack(alignment: .leading, spacing: 12) {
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
                    .disabled(isSending)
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
            ledMode: ledMode.rawValue
        )

        do {
            let res = try await ApiClient.shared.broadcastNotification(req)
            isError = false
            statusMessage = "Broadcast #\(res.broadcastId) sent to \(res.recipientCount) fans (\(req.ledMode))"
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
