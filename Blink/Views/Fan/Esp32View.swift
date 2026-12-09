import SwiftUI

struct Esp32View: View {
    @EnvironmentObject private var bleManager: BleManager

    @State private var savedMac: String?
    @State private var savedName: String?
    @State private var actionFeedback: String?
    @State private var isFeedbackError = false
    @State private var showForgetConfirmation = false
    @State private var isSaving = false
    @State private var isForgetting = false

    private var hasSavedDevice: Bool {
        !(savedMac?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
    }

    private var isPairedAndConnected: Bool {
        guard bleManager.isConnected, hasSavedDevice else { return false }
        if let saved = savedMac, let activeId = bleManager.connectedDeviceIdentifier,
           saved.caseInsensitiveCompare(activeId) == .orderedSame {
            return true
        }
        return bleManager.connectedDeviceName?.caseInsensitiveCompare(savedName ?? BleManager.defaultDeviceName) == .orderedSame
    }

    private var connectionBadgeTitle: String {
        if isPairedAndConnected {
            return "Paired and Connected"
        }
        return bleManager.connectionState.rawValue
    }

    private var connectionBadgeColors: (bg: Color, fg: Color) {
        switch bleManager.connectionState {
        case .connected:
            return (BlinkColors.successContainer, BlinkColors.successGreen)
        case .connecting:
            return (BlinkColors.brandAccentContainer, BlinkColors.brandAccentDark)
        case .disconnected:
            return (BlinkColors.brandPrimaryContainer, BlinkColors.textSecondary)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Hero Status Banner
                VStack(alignment: .leading, spacing: 8) {
                    BlinkHeroBanner(
                        kind: .esp32,
                        title: "My ESP32 Beacon",
                        subtitle: bleManager.statusMessage
                    )
                    .blinkEntrance(delay: 0.02)
                    HStack(spacing: 8) {
                        Text(connectionBadgeTitle)
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(connectionBadgeColors.bg)
                            .foregroundStyle(connectionBadgeColors.fg)
                            .clipShape(Capsule())
                        Spacer()
                        if let savedMac, !savedMac.isEmpty {
                            Label(savedName ?? BleManager.defaultDeviceName, systemImage: "checkmark.seal.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(BlinkColors.brandPrimary)
                        }
                    }
                    .padding(.horizontal, 4)

                    if let savedMac, !savedMac.isEmpty {
                        HStack {
                            Text("Saved Device ID")
                                .font(.caption2)
                                .foregroundStyle(BlinkColors.textSecondary)
                            Spacer()
                            Text(savedMac)
                                .font(.caption.monospaced())
                                .foregroundStyle(BlinkColors.textSecondary)
                        }
                        .padding(.horizontal, 4)
                    }
                }

                // Scan Button
                Button {
                    if bleManager.isScanning {
                        bleManager.stopScan()
                    } else {
                        bleManager.startScan()
                    }
                } label: {
                    HStack {
                        Image(systemName: bleManager.isScanning ? "stop.circle.fill" : "dot.radiowaves.left.and.right")
                        Text(bleManager.isScanning ? "Stop Scanning" : "Scan for ESP32")
                    }
                }
                .buttonStyle(BlinkPrimaryButtonStyle())

                // Discovered Devices Card
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Nearby BLE Devices")
                            .font(.headline)
                            .foregroundStyle(BlinkColors.textPrimary)
                        Spacer()
                        Toggle("ESP32 only", isOn: $bleManager.filterEsp32Only)
                            .labelsHidden()
                            .tint(BlinkColors.brandPrimary)
                        Text("ESP32 only")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(BlinkColors.textSecondary)
                    }

                    if bleManager.discoveredDevices.isEmpty {
                        Text("Tap \"Scan for ESP32\" on a physical iPhone/iPad/Mac with Bluetooth enabled to find your ESP32_Command_Node.")
                            .font(.caption)
                            .foregroundStyle(BlinkColors.textSecondary)
                    } else {
                        ForEach(bleManager.discoveredDevices) { device in
                            Button {
                                bleManager.connect(to: device, enableAutoReconnect: true)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(device.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(BlinkColors.textPrimary)
                                        Text(device.id.uuidString)
                                            .font(.caption2.monospaced())
                                            .foregroundStyle(BlinkColors.textSecondary)
                                    }
                                    Spacer()
                                    Text("\(device.rssi) dBm")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(BlinkColors.brandPrimary)
                                }
                                .padding(.vertical, 6)
                            }
                            if device.id != bleManager.discoveredDevices.last?.id {
                                Divider()
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .blinkCard()

                // Save / Forget Controls
                HStack(spacing: 12) {
                    Button {
                        Task { await saveConnectedDevice() }
                    } label: {
                        Text(isSaving ? "Saving..." : "Save to Account")
                    }
                    .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.brandPrimary, expands: true))
                    .disabled(!bleManager.isConnected || isSaving || isForgetting)

                    Button {
                        showForgetConfirmation = true
                    } label: {
                        Text(isForgetting ? "Forgetting..." : "Forget ESP32")
                    }
                    .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.errorRed, expands: true))
                    .disabled((!hasSavedDevice && !bleManager.isConnected) || isForgetting)
                }

                // LED & Heartbeat Controls
                VStack(alignment: .leading, spacing: 12) {
                    Text("LED & Heartbeat Controls")
                        .font(.headline)
                        .foregroundStyle(BlinkColors.textPrimary)

                    HStack(spacing: 10) {
                        Button("Blink") {
                            bleManager.setLedBlink()
                            isFeedbackError = false
                            actionFeedback = "Queued Blink ('1') command"
                        }
                        .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.brandPrimary, expands: true))
                        .disabled(!bleManager.isConnected)

                        Button("Solid On") {
                            bleManager.setLedSolidOn()
                            isFeedbackError = false
                            actionFeedback = "Queued Solid On ('2') command"
                        }
                        .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.brandAccentDark, expands: true))
                        .disabled(!bleManager.isConnected)

                        Button("Off") {
                            bleManager.setLedOff()
                            isFeedbackError = false
                            actionFeedback = "Queued Off ('0') command"
                        }
                        .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.textSecondary, expands: true))
                        .disabled(!bleManager.isConnected)
                    }

                    Button {
                        bleManager.sendHeartbeat()
                        isFeedbackError = false
                        actionFeedback = "Sent Heartbeat Ping ('H')"
                    } label: {
                        Label("Send Heartbeat Ping", systemImage: "waveform.path.ecg")
                    }
                    .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.successGreen, expands: true))
                    .disabled(!bleManager.isConnected)

                    if let actionFeedback {
                        Text(actionFeedback)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(isFeedbackError ? BlinkColors.errorRed : BlinkColors.brandPrimary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .blinkCard()
                .blinkEntrance(delay: 0.14)
            }
            .padding(16)
        }
        .background(BlinkDashboardBackdrop())
        .animation(.spring(response: 0.35, dampingFraction: 0.78), value: bleManager.connectionState)
        .animation(.spring(response: 0.35, dampingFraction: 0.78), value: actionFeedback)
        .confirmationDialog(
            "Forget ESP32",
            isPresented: $showForgetConfirmation,
            titleVisibility: .visible
        ) {
            Button("Forget Device", role: .destructive) {
                Task { await forgetEsp32() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Unpair and remove this ESP32 device from your Blink account?")
        }
        .task {
            await loadSavedProfile()
        }
    }

    private func loadSavedProfile() async {
        do {
            let profile = try await ApiClient.shared.getFanProfile()
            savedMac = profile.esp32MacAddress
            savedName = profile.bluetoothName
            if let mac = profile.esp32MacAddress, !mac.isEmpty {
                TokenManager.shared.saveEsp32(macOrIdentifier: mac, bluetoothName: profile.bluetoothName)
                if !bleManager.isConnected {
                    _ = bleManager.connectToSavedDevice(identifierOrMac: mac, expectedName: profile.bluetoothName)
                }
            }
        } catch is CancellationError {
            return
        } catch {
            isFeedbackError = true
            actionFeedback = error.localizedDescription
        }
    }

    private func saveConnectedDevice() async {
        guard let id = bleManager.connectedDeviceIdentifier else { return }
        let name = bleManager.connectedDeviceName ?? BleManager.defaultDeviceName
        isSaving = true
        defer { isSaving = false }

        do {
            let updated = try await ApiClient.shared.updateEsp32(macAddress: id, bluetoothName: name)
            savedMac = updated.esp32MacAddress
            savedName = updated.bluetoothName
            TokenManager.shared.saveEsp32(macOrIdentifier: id, bluetoothName: name)
            isFeedbackError = false
            actionFeedback = "Saved \(name) to your Blink account."
        } catch is CancellationError {
            return
        } catch {
            isFeedbackError = true
            actionFeedback = error.localizedDescription
        }
    }

    private func forgetEsp32() async {
        guard !isForgetting else { return }
        isForgetting = true
        defer { isForgetting = false }

        do {
            _ = try await ApiClient.shared.forgetEsp32()
            bleManager.disconnect()
            TokenManager.shared.clearSavedEsp32()
            savedMac = nil
            savedName = nil
            isFeedbackError = false
            actionFeedback = "ESP32 forgotten — scan to pair a new device."
        } catch is CancellationError {
            return
        } catch {
            isFeedbackError = true
            actionFeedback = error.localizedDescription
        }
    }
}
