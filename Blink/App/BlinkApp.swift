import SwiftUI
import UIKit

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

    init(
        tokenManager: TokenManager = .shared,
        bleManager: BleManager = .shared,
        syncManager: NotificationSyncManager = .shared
    ) {
        self.tokenManager = tokenManager
        self.bleManager = bleManager
        self.syncManager = syncManager
        restoreSession()
    }

    func restoreSession() {
        if tokenManager.isLoggedIn(),
           let roleStr = tokenManager.getRole(),
           let role = UserRole(rawValue: roleStr.uppercased()) {
            currentRole = role
            currentUserId = tokenManager.getUserId()
            isAuthenticated = true
            if role == .fan {
                startFanBackgroundServices()
            }
        } else {
            isAuthenticated = false
        }
    }

    func completeLogin(response: LoginResponse) {
        let role = UserRole(rawValue: response.role.uppercased()) ?? .fan
        tokenManager.saveSession(token: response.token, userId: response.userId, role: role.rawValue)
        currentRole = role
        currentUserId = response.userId
        isAuthenticated = true

        if role == .fan {
            startFanBackgroundServices()
        }
    }

    func logout() {
        syncManager.cancelPeriodicSync()
        bleManager.disconnect()
        tokenManager.clearSession()
        isAuthenticated = false
        currentUserId = 0
        currentRole = .fan
    }

    private func startFanBackgroundServices() {
        syncManager.requestNotificationPermissions()
        syncManager.schedulePeriodicSync()
        if let savedId = tokenManager.getSavedEsp32Identifier() {
            _ = bleManager.connectToSavedDevice(
                identifierOrMac: savedId,
                expectedName: tokenManager.getSavedEsp32Name()
            )
        }
    }
}

@main
struct BlinkApp: App {
    @UIApplicationDelegateAdaptor(BlinkAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var session = AppSessionStore()
    @StateObject private var bleManager = BleManager.shared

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
