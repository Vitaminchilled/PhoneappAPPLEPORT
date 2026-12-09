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
    private static let lastNotifiedAlertKey = "blink.sync.lastNotifiedAlertId"

    private let apiClient: ApiClient
    private let tokenManager: TokenManager
    private let bleManager: BleManager
    private let defaults: UserDefaults
    private let registrationLock = NSLock()
    private var hasRegisteredBackgroundTask = false

    init(
        apiClient: ApiClient = .shared,
        tokenManager: TokenManager = .shared,
        bleManager: BleManager = .shared,
        defaults: UserDefaults = .standard
    ) {
        self.apiClient = apiClient
        self.tokenManager = tokenManager
        self.bleManager = bleManager
        self.defaults = defaults
    }

    /// Registers the background app refresh task handler at app launch (idempotent).
    func registerBackgroundTask() {
        registrationLock.lock()
        guard !hasRegisteredBackgroundTask else {
            registrationLock.unlock()
            return
        }
        hasRegisteredBackgroundTask = true
        registrationLock.unlock()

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

    func resetLastNotifiedAlert() {
        defaults.removeObject(forKey: Self.lastNotifiedAlertKey)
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

            let savedMac = tokenManager.getSavedEsp32Identifier()
            if let savedMac, !bleManager.isConnected {
                _ = bleManager.connectToSavedDevice(
                    identifierOrMac: savedMac,
                    expectedName: tokenManager.getSavedEsp32Name()
                )
            }

            let hasHardwareTarget = bleManager.isConnected || savedMac != nil
            if let newestUnread = unread.first {
                if hasHardwareTarget {
                    bleManager.queueWrite(.blink)
                }
                if postLocalNotification {
                    let lastNotifiedId = defaults.object(forKey: Self.lastNotifiedAlertKey) as? Int
                    if newestUnread.notificationId != lastNotifiedId {
                        defaults.set(newestUnread.notificationId, forKey: Self.lastNotifiedAlertKey)
                        await scheduleLocalBanner(for: newestUnread, unreadCount: unread.count)
                    } else {
                        try? await UNUserNotificationCenter.current().setBadgeCount(unread.count)
                    }
                }
            } else {
                if hasHardwareTarget {
                    bleManager.queueWrite(.off)
                }
                if postLocalNotification {
                    try? await UNUserNotificationCenter.current().setBadgeCount(0)
                }
            }
            return true
        } catch {
            return false
        }
    }

    private final class OneShotTaskCompleter: @unchecked Sendable {
        private let lock = NSLock()
        private var isCompleted = false
        private let task: BGAppRefreshTask

        init(task: BGAppRefreshTask) {
            self.task = task
        }

        func complete(success: Bool) {
            lock.lock()
            guard !isCompleted else {
                lock.unlock()
                return
            }
            isCompleted = true
            lock.unlock()
            task.setTaskCompleted(success: success)
        }
    }

    private func handleAppRefresh(task: BGAppRefreshTask) {
        schedulePeriodicSync()

        let completer = OneShotTaskCompleter(task: task)

        let syncTask = Task {
            let success = await syncNow(postLocalNotification: true)
            completer.complete(success: !Task.isCancelled && success)
        }

        task.expirationHandler = {
            syncTask.cancel()
            completer.complete(success: false)
        }
    }

    private func scheduleLocalBanner(for alert: NotificationItem, unreadCount: Int) async {
        let content = UNMutableNotificationContent()
        content.title = unreadCount == 1 ? alert.title : "\(unreadCount) new artist alerts"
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
