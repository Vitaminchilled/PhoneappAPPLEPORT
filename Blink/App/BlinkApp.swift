import Combine
import SwiftUI
import UIKit
import UserNotifications

final class BlinkAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        NotificationSyncManager.shared.registerBackgroundTask()
        return true
    }
}

@MainActor
final class AppSessionStore: ObservableObject {

    @Published var isAuthenticated: Bool = false
    @Published var currentRole: UserRole = .fan
    @Published var currentUserId: Int = 0

    private let tokenManager: TokenManager
    private let bleManager: BleManager
    private let syncManager: NotificationSyncManager
    private let apiClient: ApiClient
    private var sessionExpiredCancellable: AnyCancellable?

    init(
        tokenManager: TokenManager = .shared,
        bleManager: BleManager = .shared,
        syncManager: NotificationSyncManager = .shared,
        apiClient: ApiClient = .shared
    ) {
        self.tokenManager = tokenManager
        self.bleManager = bleManager
        self.syncManager = syncManager
        self.apiClient = apiClient
        self.sessionExpiredCancellable = NotificationCenter.default
            .publisher(for: .blinkSessionExpired)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self, self.isAuthenticated else { return }
                self.logout()
            }
        restoreSession()
    }

    func restoreSession() {
        guard let token = tokenManager.getToken() else {
            isAuthenticated = false
            return
        }

        if TokenManager.isTokenExpiredOrCorrupted(token) {
            tokenManager.clearSession()
            isAuthenticated = false
            currentUserId = 0
            currentRole = .fan
            return
        }

        if let roleStr = tokenManager.getRole(),
           let role = UserRole(rawValue: roleStr.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()) {
            currentRole = role
            currentUserId = tokenManager.getUserId()
            isAuthenticated = true
            if role == .fan {
                startFanBackgroundServices()
            }
        } else {
            tokenManager.clearSession()
            isAuthenticated = false
            currentUserId = 0
            currentRole = .fan
        }
    }

    func completeLogin(response: LoginResponse) {
        let normalizedRole = response.role.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let role = UserRole(rawValue: normalizedRole) ?? .fan
        tokenManager.saveSession(token: response.token, userId: response.userId, role: role.rawValue)
        currentRole = role
        currentUserId = response.userId
        isAuthenticated = true

        if role == .fan {
            startFanBackgroundServices()
        } else {
            syncManager.cancelPeriodicSync()
            bleManager.disconnect()
        }
    }

    func logout() {
        syncManager.cancelPeriodicSync()
        syncManager.resetLastNotifiedAlert()
        bleManager.disconnect()
        tokenManager.clearSession()
        isAuthenticated = false
        currentUserId = 0
        currentRole = .fan
        Task {
            try? await UNUserNotificationCenter.current().setBadgeCount(0)
        }
    }

    private func startFanBackgroundServices() {
        syncManager.requestNotificationPermissions()
        syncManager.schedulePeriodicSync()
        if let savedId = tokenManager.getSavedEsp32Identifier() {
            _ = bleManager.connectToSavedDevice(
                identifierOrMac: savedId,
                expectedName: tokenManager.getSavedEsp32Name()
            )
            return
        }

        // Mirror Android FanDashboardActivity.autoReconnectSavedEsp32():
        // fetch remote profile when local ESP32 cache is empty so auto-reconnect starts immediately.
        Task { [weak self] in
            guard let self else { return }
            do {
                let profile = try await self.apiClient.getFanProfile()
                guard self.isAuthenticated, self.currentRole == .fan else { return }
                if let mac = profile.esp32MacAddress?.trimmingCharacters(in: .whitespacesAndNewlines),
                   !mac.isEmpty {
                    self.tokenManager.saveEsp32(macOrIdentifier: mac, bluetoothName: profile.bluetoothName)
                    if !self.bleManager.isConnected {
                        _ = self.bleManager.connectToSavedDevice(
                            identifierOrMac: mac,
                            expectedName: profile.bluetoothName
                        )
                    }
                }
            } catch {
                // Silent fallback: Esp32View still allows manual scanning and pairing
            }
        }
    }
}

@main
struct BlinkApp: App {
    @UIApplicationDelegateAdaptor(BlinkAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var session = AppSessionStore()
    @ObservedObject private var bleManager = BleManager.shared

    var body: some Scene {
        WindowGroup {
            RootRouterView()
                .environmentObject(session)
                .environmentObject(bleManager)
                .tint(BlinkColors.brandPrimary)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background && session.isAuthenticated && session.currentRole == .fan {
                NotificationSyncManager.shared.schedulePeriodicSync()
            }
        }
    }
}
