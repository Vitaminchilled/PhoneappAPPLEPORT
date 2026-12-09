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

        // Session logout should clear token & paired ESP32 without wiping custom API base URL
        tokenManager.saveSession(token: "tok_logout", userId: 7, role: "FAN")
        tokenManager.saveEsp32(macOrIdentifier: "11:22:33:44:55:66", bluetoothName: "ESP32_Command_Node")
        tokenManager.clearSession()

        XCTAssertFalse(tokenManager.isLoggedIn())
        XCTAssertNil(tokenManager.getToken())
        XCTAssertNil(tokenManager.getSavedEsp32Identifier())
        XCTAssertNil(tokenManager.getSavedEsp32Name())
        XCTAssertEqual(tokenManager.getApiBaseUrl(), "https://live.example.com/prod/")

        tokenManager.clearApiBaseUrl()
        XCTAssertNil(tokenManager.getApiBaseUrl())
    }

    func testJwtExpiryAndCorruptionValidation() {
        let header = Data(#"{"alg":"HS256","typ":"JWT"}"#.utf8).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")

        let futureExp = Int(Date().timeIntervalSince1970) + 3600
        let validPayload = Data("{\"sub\":\"1\",\"role\":\"FAN\",\"exp\":\(futureExp)}".utf8)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        let validJwt = "\(header).\(validPayload).signature"
        XCTAssertFalse(TokenManager.isTokenExpiredOrCorrupted(validJwt))

        let pastExp = Int(Date().timeIntervalSince1970) - 60
        let expiredPayload = Data("{\"sub\":\"1\",\"role\":\"FAN\",\"exp\":\(pastExp)}".utf8)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        let expiredJwt = "\(header).\(expiredPayload).signature"
        XCTAssertTrue(TokenManager.isTokenExpiredOrCorrupted(expiredJwt))

        XCTAssertTrue(TokenManager.isTokenExpiredOrCorrupted("malformed.jwt"))
        XCTAssertTrue(TokenManager.isTokenExpiredOrCorrupted("a.not_valid_json_base64.c"))
        XCTAssertFalse(TokenManager.isTokenExpiredOrCorrupted("mock_fan_token_1"))

        tokenManager.saveSession(token: expiredJwt, userId: 1, role: "FAN")
        XCTAssertFalse(tokenManager.isLoggedIn())

        tokenManager.saveSession(token: validJwt, userId: 1, role: "FAN")
        XCTAssertTrue(tokenManager.isLoggedIn())
    }
}
