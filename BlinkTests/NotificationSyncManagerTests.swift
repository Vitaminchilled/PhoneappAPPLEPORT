import XCTest
@testable import Blink

final class NotificationSyncManagerTests: XCTestCase {

    private var suiteName: String!
    private var defaults: UserDefaults!
    private var tokenManager: TokenManager!
    private var apiClient: ApiClient!
    private var bleManager: BleManager!
    private var syncManager: NotificationSyncManager!

    override func setUp() {
        super.setUp()
        suiteName = "blink.sync.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        tokenManager = TokenManager(defaults: defaults, keychainService: suiteName)
        apiClient = ApiClient(tokenManager: tokenManager)
        apiClient.resetForTesting()
        apiClient.setMockModeForTesting(true)
        bleManager = BleManager(autoInitializeCentral: false)
        syncManager = NotificationSyncManager(
            apiClient: apiClient,
            tokenManager: tokenManager,
            bleManager: bleManager,
            defaults: defaults
        )
    }

    override func tearDown() {
        bleManager.disconnect()
        apiClient.resetForTesting()
        tokenManager.clearAll()
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testSyncSkipsWhenLoggedOutOrNonFanRole() async {
        let loggedOutResult = await syncManager.syncNow(postLocalNotification: false)
        XCTAssertFalse(loggedOutResult)
        XCTAssertEqual(bleManager.pendingWriteCount, 0)

        tokenManager.saveSession(token: "artist_tok", userId: 2, role: "ARTIST")
        let artistResult = await syncManager.syncNow(postLocalNotification: false)
        XCTAssertFalse(artistResult)
        XCTAssertEqual(bleManager.pendingWriteCount, 0)
    }

    func testSyncQueuesBlinkWhenUnreadExistsAndOffWhenAllRead() async throws {
        tokenManager.saveSession(token: "fan_tok", userId: 1, role: "FAN")
        tokenManager.saveEsp32(macOrIdentifier: "AA:BB:CC:11:22:33", bluetoothName: "ESP32_Command_Node")

        // Mock backend seeds 3 unread notifications -> sync should queue .blink
        let firstSync = await syncManager.syncNow(postLocalNotification: false)
        XCTAssertTrue(firstSync)
        XCTAssertEqual(bleManager.pendingWriteCount, 1)
        XCTAssertEqual(bleManager.lastQueuedCommand, .blink)

        // Mark every unread notification as read
        let allAlerts = try await apiClient.getNotifications()
        for alert in allAlerts where !alert.readStatus {
            _ = try await apiClient.markAsRead(notificationId: alert.notificationId)
        }

        bleManager.disconnect()
        XCTAssertEqual(bleManager.pendingWriteCount, 0)

        // Next sync sees zero unread alerts -> queues .off
        let secondSync = await syncManager.syncNow(postLocalNotification: false)
        XCTAssertTrue(secondSync)
        XCTAssertEqual(bleManager.pendingWriteCount, 1)
        XCTAssertEqual(bleManager.lastQueuedCommand, .off)
    }
}
