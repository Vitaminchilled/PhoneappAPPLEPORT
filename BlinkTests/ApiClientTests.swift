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
}
