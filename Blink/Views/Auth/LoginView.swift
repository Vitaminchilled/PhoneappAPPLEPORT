import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var session: AppSessionStore

    @State private var email: String = "fan@mock.com"
    @State private var password: String = "password"
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showRegister = false
    @State private var showForgotPassword = false
    @State private var errorShakeCount = 0

    var body: some View {
        ZStack {
            BlinkAuthWaveBackground()

            ScrollView {
                VStack(spacing: 18) {
                    // Brand Header
                    VStack(spacing: 10) {
                        BlinkLogoMark(size: 82)
                        Text("Blink")
                            .font(.system(size: 38, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Instant artist alerts & ESP32 LED sync")
                            .font(.subheadline)
                            .foregroundStyle(BlinkColors.textOnBrandMuted)
                    }
                    .padding(.top, 28)
                    .blinkEntrance(delay: 0.02)

                    // Login Card
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Welcome Back")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(BlinkColors.textPrimary)

                        TextField("Email address", text: $email)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .blinkInputField()

                        SecureField("Password", text: $password)
                            .blinkInputField()

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(BlinkColors.errorRed)
                        }

                        Button {
                            Task { await performLogin() }
                        } label: {
                            if isLoading {
                                ProgressView().tint(.white)
                            } else {
                                Text("Log In")
                            }
                        }
                        .buttonStyle(BlinkPrimaryButtonStyle())
                        .disabled(isLoading)

                        HStack {
                            Button("Create Account") {
                                showRegister = true
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(BlinkColors.brandPrimary)

                            Spacer()

                            Button("Forgot Password?") {
                                showForgotPassword = true
                            }
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(BlinkColors.textSecondary)
                        }
                        .padding(.top, 4)
                    }
                    .blinkCard(padding: 20)
                    .blinkShake(trigger: errorShakeCount)
                    .blinkEntrance(delay: 0.10)

                    // Quick Demo Sign-In Card
                    VStack(spacing: 10) {
                        Text("Quick Demo Sign-In (auto-fills credentials)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(BlinkColors.textSecondary)

                        HStack(spacing: 10) {
                            demoRoleButton(title: "Fan", demoEmail: "fan@mock.com")
                            demoRoleButton(title: "Artist", demoEmail: "artist@mock.com")
                            demoRoleButton(title: "Admin", demoEmail: "admin@mock.com")
                        }
                    }
                    .blinkCard(padding: 16)
                    .blinkEntrance(delay: 0.18)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
        }
        .sheet(isPresented: $showRegister) {
            RegisterView()
                .environmentObject(session)
        }
        .sheet(isPresented: $showForgotPassword) {
            ForgotPasswordSheet(initialEmail: email)
        }
    }

    private func demoRoleButton(title: String, demoEmail: String) -> some View {
        Button(title) {
            email = demoEmail
            password = "password"
            errorMessage = nil
        }
        .buttonStyle(BlinkSecondaryButtonStyle(expands: true))
    }

    private func performLogin() async {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty, !password.isEmpty else {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                errorMessage = "Email and password are required."
                errorShakeCount += 1
            }
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let response = try await ApiClient.shared.login(email: trimmedEmail, password: password)
            session.completeLogin(response: response)
        } catch is CancellationError {
            return
        } catch {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                errorMessage = error.localizedDescription
                errorShakeCount += 1
            }
        }
    }
}

struct ForgotPasswordSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var email: String
    @State private var resetCode: String = ""
    @State private var newPassword: String = ""
    @State private var stepTwo = false
    @State private var resetCompleted = false
    @State private var statusMessage: String?
    @State private var isError = false
    @State private var isSubmitting = false

    init(initialEmail: String) {
        _email = State(initialValue: initialEmail)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text(stepTwo ? "Enter Reset Code & New Password" : "Reset Your Blink Password")
                    .font(.headline)
                    .foregroundStyle(BlinkColors.textPrimary)

                TextField("Account email", text: $email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .blinkInputField()

                if stepTwo {
                    TextField("6-digit reset code (Demo: 123456)", text: $resetCode)
                        .keyboardType(.numberPad)
                        .blinkInputField()

                    SecureField("New password (min 6 chars)", text: $newPassword)
                        .blinkInputField()
                }

                if let statusMessage {
                    Text(statusMessage)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(isError ? BlinkColors.errorRed : BlinkColors.successGreen)
                }

                Button {
                    if resetCompleted {
                        dismiss()
                    } else {
                        Task {
                            if stepTwo {
                                await confirmReset()
                            } else {
                                await requestResetCode()
                            }
                        }
                    }
                } label: {
                    if isSubmitting {
                        ProgressView().tint(.white)
                    } else if resetCompleted {
                        Text("Done")
                    } else {
                        Text(stepTwo ? "Update Password" : "Send Reset Code")
                    }
                }
                .buttonStyle(BlinkPrimaryButtonStyle())
                .disabled(isSubmitting)

                if !stepTwo && !resetCompleted {
                    Button("Already have a reset code?") {
                        isError = false
                        statusMessage = nil
                        stepTwo = true
                    }
                    .buttonStyle(BlinkSecondaryButtonStyle(expands: true))
                    .disabled(isSubmitting)
                }

                Spacer()
            }
            .padding(20)
            .background(BlinkDashboardBackdrop())
            .navigationTitle("Password Recovery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private func requestResetCode() async {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            isError = true
            statusMessage = "Please enter your email address."
            return
        }
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            let res = try await ApiClient.shared.requestPasswordReset(email: trimmed)
            isError = false
            statusMessage = res.message
            stepTwo = true
        } catch is CancellationError {
            return
        } catch {
            isError = true
            statusMessage = error.localizedDescription
        }
    }

    private func confirmReset() async {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCode = resetCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty else {
            isError = true
            statusMessage = "Please enter your email address."
            return
        }
        guard !trimmedCode.isEmpty else {
            isError = true
            statusMessage = "Please enter the reset code."
            return
        }
        guard newPassword.count >= 6 else {
            isError = true
            statusMessage = "New password must be at least 6 characters."
            return
        }
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            let res = try await ApiClient.shared.resetPassword(
                email: trimmedEmail,
                resetCode: trimmedCode,
                newPassword: newPassword
            )
            isError = false
            resetCompleted = true
            resetCode = ""
            newPassword = ""
            statusMessage = res.message
        } catch is CancellationError {
            return
        } catch {
            isError = true
            statusMessage = error.localizedDescription
        }
    }
}
