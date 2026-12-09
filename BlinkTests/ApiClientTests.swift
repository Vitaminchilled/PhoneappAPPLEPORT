import XCTest
@testable import Blink

final class ApiClientTests: XCTestCase {

    override func setUp() {
        super.setUp()
        ApiClient.shared.resetForTesting()
    }

    override func tearDown() {
        ApiClient.shared.resetForTesting()
        super.tearDown()
    }

    func testPlaceholderUrlEnablesMockBackendAndLiveUrlDisablesIt() {
        XCTAssertEqual(ApiClient.shared.currentBaseUrl, ApiClient.placeholderBaseURL)
        XCTAssertTrue(ApiClient.shared.isUsingMockBackend())

        ApiClient.shared.setBaseUrlForTesting("https://abc123.execute-api.us-east-1.amazonaws.com/prod")
        XCTAssertEqual(
            ApiClient.shared.currentBaseUrl,
            "https://abc123.execute-api.us-east-1.amazonaws.com/prod/"
        )
        XCTAssertFalse(ApiClient.shared.isUsingMockBackend())
    }

    func testNormalizeUrlHandlesEmptyAndWhitespace() {
        XCTAssertEqual(ApiClient.normalizeUrl("   "), "")
        XCTAssertEqual(ApiClient.normalizeUrl("https://api.example.com/v1"), "https://api.example.com/v1/")
        XCTAssertEqual(ApiClient.normalizeUrl("https://api.example.com/v1/"), "https://api.example.com/v1/")
    }

    func testInvalidBaseUrlThrowsInvalidURLError() async {
        ApiClient.shared.setBaseUrlForTesting("")
        do {
            _ = try await ApiClient.shared.getNotifications()
            XCTFail("Expected ApiError.invalidURL")
        } catch let error as ApiError {
            XCTAssertEqual(error, .invalidURL)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}
