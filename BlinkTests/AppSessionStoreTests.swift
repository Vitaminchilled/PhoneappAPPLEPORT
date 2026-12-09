import XCTest
@testable import Blink

final class AppSessionStoreTests: XCTestCase {

    private var suiteName: String!
    private var defaults: UserDefaults!
    private var tokenManager: TokenManager!
    private var apiClient: ApiClient!
    private var bleManager: BleManager!
    private var syncManager: NotificationSyncManager!

    override func setUp() {
        super.setUp()
        suiteName = "blink.session.tests.\(UUID().uuidString)"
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

    @MainActor
    func testCompleteLoginRoutesAllThreeRolesAndPersistsSession() {
        let store = AppSessionStore(
            tokenManager: tokenManager,
            bleManager: bleManager,
            syncManager: syncManager,
            apiClient: apiClient
        )
        XCTAssertFalse(store.isAuthenticated)

        store.completeLogin(response: LoginResponse(token: "fan_jwt", userId: 1, role: "fan"))
        XCTAssertTrue(store.isAuthenticated)
        XCTAssertEqual(store.currentRole, .fan)
        XCTAssertEqual(store.currentUserId, 1)
        XCTAssertEqual(tokenManager.getRole(), "FAN")

        store.completeLogin(response: LoginResponse(token: "artist_jwt", userId: 2, role: "ARTIST"))
        XCTAssertEqual(store.currentRole, .artist)
        XCTAssertEqual(store.currentUserId, 2)
        XCTAssertEqual(tokenManager.getRole(), "ARTIST")

        store.completeLogin(response: LoginResponse(token: "admin_jwt", userId: 3, role: " ADMIN "))
        XCTAssertEqual(store.currentRole, .admin)
        XCTAssertEqual(store.currentUserId, 3)
        XCTAssertEqual(tokenManager.getRole(), "ADMIN")
    }

    @MainActor
    func testRestoreSessionLoadsPersistedRoleAndLogoutClearsSessionAndEsp32() {
        tokenManager.saveSession(token: "saved_admin_jwt", userId: 3, role: "ADMIN")
        tokenManager.saveEsp32(macOrIdentifier: "AA:BB:CC:11:22:33", bluetoothName: "ESP32_Command_Node")
        tokenManager.saveApiBaseUrl("https://live.example.com/prod/")

        let store = AppSessionStore(
            tokenManager: tokenManager,
            bleManager: bleManager,
            syncManager: syncManager,
            apiClient: apiClient
        )
        XCTAssertTrue(store.isAuthenticated)
        XCTAssertEqual(store.currentRole, .admin)
        XCTAssertEqual(store.currentUserId, 3)

        store.logout()
        XCTAssertFalse(store.isAuthenticated)
        XCTAssertEqual(store.currentRole, .fan)
        XCTAssertEqual(store.currentUserId, 0)
        XCTAssertFalse(tokenManager.isLoggedIn())
        XCTAssertNil(tokenManager.getSavedEsp32Identifier())
        XCTAssertEqual(tokenManager.getApiBaseUrl(), "https://live.example.com/prod/")
    }

    @MainActor
    func testFanLoginFetchesRemoteEsp32ProfileWhenLocalCacheIsEmpty() async throws {
        let store = AppSessionStore(
            tokenManager: tokenManager,
            bleManager: bleManager,
            syncManager: syncManager,
            apiClient: apiClient
        )
        XCTAssertNil(tokenManager.getSavedEsp32Identifier())

        store.completeLogin(response: LoginResponse(token: "fan_jwt", userId: 1, role: "FAN"))

        // Wait briefly for startFanBackgroundServices() profile fetch Task to persist remote ESP32
        let deadline = Date().addingTimeInterval(3.0)
        while tokenManager.getSavedEsp32Identifier() == nil && Date() < deadline {
            try await Task.sleep(nanoseconds: 25_000_000)
        }

        XCTAssertEqual(tokenManager.getSavedEsp32Identifier(), "AA:BB:CC:11:22:33")
        XCTAssertEqual(tokenManager.getSavedEsp32Name(), "ESP32_Command_Node")
    }

    @MainActor
    func testRestoreSessionClearsExpiredOrCorruptedJwtAndRoutesToLogin() {
        let header = Data(#"{"alg":"HS256","typ":"JWT"}"#.utf8).base64EncodedString()
        let pastExp = Int(Date().timeIntervalSince1970) - 120
        let expiredPayload = Data("{\"sub\":\"1\",\"exp\":\(pastExp)}".utf8).base64EncodedString()
        let expiredJwt = "\(header).\(expiredPayload).sig"

        tokenManager.saveSession(token: expiredJwt, userId: 1, role: "FAN")
        let store = AppSessionStore(
            tokenManager: tokenManager,
            bleManager: bleManager,
            syncManager: syncManager,
            apiClient: apiClient
        )

        XCTAssertFalse(store.isAuthenticated)
        XCTAssertNil(tokenManager.getToken())
        XCTAssertNil(tokenManager.getRole())
    }
}
