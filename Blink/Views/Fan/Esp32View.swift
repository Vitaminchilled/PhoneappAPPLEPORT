import SwiftUI

struct Esp32View: View {
    @EnvironmentObject private var bleManager: BleManager

    @State private var savedMac: String?
    @State private var savedName: String?
    @State private var actionFeedback: String?
    @State private var showForgetConfirmation = false
    @State private var isSaving = false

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
                    if let savedMac, !savedMac.isEmpty {
                        HStack {
                            Label("Saved: \(savedName ?? BleManager.defaultDeviceName)", systemImage: "checkmark.seal.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(BlinkColors.brandPrimary)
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
                    Text("Nearby BLE Devices")
                        .font(.headline)
                        .foregroundStyle(BlinkColors.textPrimary)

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
                            Divider()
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
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.brandPrimary))
                    .disabled(!bleManager.isConnected || isSaving)

                    Button {
                        showForgetConfirmation = true
                    } label: {
                        Text("Forget ESP32")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.errorRed))
                    .disabled(savedMac == nil && !bleManager.isConnected)
                }

                // LED & Heartbeat Controls
                VStack(alignment: .leading, spacing: 12) {
                    Text("LED & Heartbeat Controls")
                        .font(.headline)
                        .foregroundStyle(BlinkColors.textPrimary)

                    HStack(spacing: 10) {
                        Button("Blink") {
                            bleManager.setLedBlink()
                            actionFeedback = "Queued Blink ('1') command"
                        }
                        .frame(maxWidth: .infinity)
                        .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.brandPrimary))
                        .disabled(!bleManager.isConnected)

                        Button("Solid On") {
                            bleManager.setLedSolidOn()
                            actionFeedback = "Queued Solid On ('2') command"
                        }
                        .frame(maxWidth: .infinity)
                        .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.brandAccentDark))
                        .disabled(!bleManager.isConnected)

                        Button("Off") {
                            bleManager.setLedOff()
                            actionFeedback = "Queued Off ('0') command"
                        }
                        .frame(maxWidth: .infinity)
                        .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.textSecondary))
                        .disabled(!bleManager.isConnected)
                    }

                    Button {
                        bleManager.sendHeartbeat()
                        actionFeedback = "Sent Heartbeat Ping ('H')"
                    } label: {
                        Label("Send Heartbeat Ping", systemImage: "waveform.path.ecg")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(BlinkSecondaryButtonStyle(tint: BlinkColors.successGreen))
                    .disabled(!bleManager.isConnected)

                    if let actionFeedback {
                        Text(actionFeedback)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(BlinkColors.brandPrimary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .blinkCard()
            }
            .padding(16)
        }
        .background(BlinkColors.surfaceBg)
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
        } catch {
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
            actionFeedback = "Saved \(name) to your Blink account."
        } catch {
            actionFeedback = error.localizedDescription
        }
    }

    private func forgetEsp32() async {
        do {
            _ = try await ApiClient.shared.forgetEsp32()
            bleManager.disconnect()
            TokenManager.shared.clearSavedEsp32()
            savedMac = nil
            savedName = nil
            actionFeedback = "ESP32 forgotten — scan to pair a new device."
        } catch {
            actionFeedback = error.localizedDescription
        }
    }
}
