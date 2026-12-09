import XCTest
@testable import Blink

final class TokenManagerTests: XCTestCase {

    private var suiteName: String!
    private var tokenManager: TokenManager!

    override func setUp() {
        super.setUp()
        suiteName = "blink.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        tokenManager = TokenManager(defaults: defaults, keychainService: suiteName)
    }

    override func tearDown() {
        tokenManager.clearAll()
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testSaveAndClearSession() {
        XCTAssertFalse(tokenManager.isLoggedIn())

        tokenManager.saveSession(token: "jwt_test_123", userId: 42, role: "artist")
        XCTAssertTrue(tokenManager.isLoggedIn())
        XCTAssertEqual(tokenManager.getToken(), "jwt_test_123")
        XCTAssertEqual(tokenManager.getUserId(), 42)
        XCTAssertEqual(tokenManager.getRole(), "ARTIST")

        tokenManager.clearSession()
        XCTAssertFalse(tokenManager.isLoggedIn())
        XCTAssertNil(tokenManager.getToken())
        XCTAssertNil(tokenManager.getRole())
    }

    func testSaveAndClearEsp32AndApiBaseUrl() {
        tokenManager.saveEsp32(macOrIdentifier: "AA:BB:CC:11:22:33", bluetoothName: "ESP32_Command_Node")
        XCTAssertEqual(tokenManager.getSavedEsp32Identifier(), "AA:BB:CC:11:22:33")
        XCTAssertEqual(tokenManager.getSavedEsp32Name(), "ESP32_Command_Node")

        tokenManager.clearSavedEsp32()
        XCTAssertNil(tokenManager.getSavedEsp32Identifier())

        tokenManager.saveApiBaseUrl("https://live.example.com/prod/")
        XCTAssertEqual(tokenManager.getApiBaseUrl(), "https://live.example.com/prod/")
    }
}
