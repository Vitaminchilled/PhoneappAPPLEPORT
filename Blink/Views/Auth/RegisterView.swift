import SwiftUI

struct RegisterView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var session: AppSessionStore

    @State private var username = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var selectedRole: UserRole = .fan
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                BlinkAuthWaveBackground()

                ScrollView {
                    VStack(spacing: 18) {
                        VStack(spacing: 8) {
                            BlinkLogoMark(size: 64)
                            Text("Create Blink Account")
                                .font(.title2.weight(.bold))
                                .foregroundStyle(.white)
                            Text("Join as a Fan or Verified Creator")
                                .font(.subheadline)
                                .foregroundStyle(BlinkColors.textOnBrandMuted)
                        }
                        .padding(.top, 12)

                        VStack(alignment: .leading, spacing: 14) {
                            TextField("Display name / Stage name", text: $username)
                                .blinkInputField()

                            TextField("Email address", text: $email)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .blinkInputField()

                            SecureField("Password (min 6 characters)", text: $password)
                                .blinkInputField()

                            SecureField("Confirm password", text: $confirmPassword)
                                .blinkInputField()

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Account Role")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(BlinkColors.textSecondary)
                                Picker("Account Role", selection: $selectedRole) {
                                    Text("Fan").tag(UserRole.fan)
                                    Text("Artist").tag(UserRole.artist)
                                }
                                .pickerStyle(.segmented)
                            }

                            if let errorMessage {
                                Text(errorMessage)
                                    .font(.footnote.weight(.medium))
                                    .foregroundStyle(BlinkColors.errorRed)
                            }

                            Button {
                                Task { await performRegister() }
                            } label: {
                                if isLoading {
                                    ProgressView().tint(.white)
                                } else {
                                    Text("Create Account")
                                }
                            }
                            .buttonStyle(BlinkPrimaryButtonStyle())
                            .disabled(isLoading)
                        }
                        .blinkCard(padding: 20)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(.white)
                }
            }
        }
    }

    private func performRegister() async {
        let trimmedName = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, !trimmedEmail.isEmpty else {
            errorMessage = "Display name and email are required."
            return
        }
        guard trimmedEmail.contains("@"), trimmedEmail.contains(".") else {
            errorMessage = "Please enter a valid email address."
            return
        }
        guard password.count >= 6 else {
            errorMessage = "Password must be at least 6 characters."
            return
        }
        guard password == confirmPassword else {
            errorMessage = "Passwords do not match."
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let response = try await ApiClient.shared.register(
                username: trimmedName,
                email: trimmedEmail,
                password: password,
                role: selectedRole.rawValue
            )
            session.completeLogin(response: response)
            dismiss()
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
