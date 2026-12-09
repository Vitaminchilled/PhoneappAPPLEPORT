import BackgroundTasks
import Foundation
import UserNotifications

/// Handles periodic background notification polling via `BGTaskScheduler` (Apple equivalent of
/// Android's `WorkManager` `NotificationSyncWorker`), posts local banners for unread alerts,
/// and triggers the paired ESP32 LED via `BleManager`.
final class NotificationSyncManager {

    static let shared = NotificationSyncManager()
    static let backgroundTaskIdentifier = "com.vitaminchilled.blink.notificationsync"
    static let refreshIntervalSeconds: TimeInterval = 15 * 60

    private let apiClient: ApiClient
    private let tokenManager: TokenManager
    private let bleManager: BleManager

    init(
        apiClient: ApiClient = .shared,
        tokenManager: TokenManager = .shared,
        bleManager: BleManager = .shared
    ) {
        self.apiClient = apiClient
        self.tokenManager = tokenManager
        self.bleManager = bleManager
    }

    /// Registers the background app refresh task handler at app launch.
    func registerBackgroundTask() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.backgroundTaskIdentifier,
            using: nil
        ) { [weak self] task in
            guard let appRefreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            self?.handleAppRefresh(task: appRefreshTask)
        }
    }

    /// Schedules the next background notification poll (15-minute earliest begin date).
    func schedulePeriodicSync() {
        guard tokenManager.isLoggedIn(), tokenManager.getRole() == UserRole.fan.rawValue else {
            return
        }
        let request = BGAppRefreshTaskRequest(identifier: Self.backgroundTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: Self.refreshIntervalSeconds)
        try? BGTaskScheduler.shared.submit(request)
    }

    func cancelPeriodicSync() {
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.backgroundTaskIdentifier)
    }

    func requestNotificationPermissions() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
    }

    /// Performs a single sync pass: fetches fan alerts, updates ESP32 LED state, and posts local banner if unread.
    @discardableResult
    func syncNow(postLocalNotification: Bool = true) async -> Bool {
        guard tokenManager.isLoggedIn(), tokenManager.getRole() == UserRole.fan.rawValue else {
            return false
        }

        do {
            let notifications = try await apiClient.getNotifications()
            let unread = notifications.filter { !$0.readStatus }

            if let savedMac = tokenManager.getSavedEsp32Identifier(), !bleManager.isConnected {
                _ = bleManager.connectToSavedDevice(
                    identifierOrMac: savedMac,
                    expectedName: tokenManager.getSavedEsp32Name()
                )
            }

            if let newestUnread = unread.first {
                bleManager.queueWrite(.blink)
                if postLocalNotification {
                    await scheduleLocalBanner(for: newestUnread, unreadCount: unread.count)
                }
            } else {
                bleManager.queueWrite(.off)
            }
            return true
        } catch {
            return false
        }
    }

    private func handleAppRefresh(task: BGAppRefreshTask) {
        schedulePeriodicSync()

        let syncTask = Task {
            let success = await syncNow(postLocalNotification: true)
            task.setTaskCompleted(success: success)
        }

        task.expirationHandler = {
            syncTask.cancel()
            task.setTaskCompleted(success: false)
        }
    }

    private func scheduleLocalBanner(for alert: NotificationItem, unreadCount: Int) async {
        let content = UNMutableNotificationContent()
        content.title = alert.title
        content.body = alert.message
        content.sound = .default
        content.badge = NSNumber(value: unreadCount)

        let request = UNNotificationRequest(
            identifier: "blink.alert.\(alert.notificationId)",
            content: content,
            trigger: nil
        )
        try? await UNUserNotificationCenter.current().add(request)
    }
}
