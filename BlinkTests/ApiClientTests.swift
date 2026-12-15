import XCTest
@testable import Blink

private final class StubRecordingURLProtocol: URLProtocol {
    private static let lock = NSLock()
    private static var recordedRequests: [URLRequest] = []
    private static var queuedResponses: [(statusCode: Int, body: Data)] = []

    static func reset() {
        lock.lock()
        recordedRequests.removeAll()
        queuedResponses.removeAll()
        lock.unlock()
    }

    static func enqueue(statusCode: Int, body: String = "") {
        lock.lock()
        queuedResponses.append((statusCode: statusCode, body: Data(body.utf8)))
        lock.unlock()
    }

    static func requests() -> [URLRequest] {
        lock.lock()
        defer { lock.unlock() }
        return recordedRequests
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: ApiError.invalidURL)
            return
        }

        Self.lock.lock()
        Self.recordedRequests.append(request)
        let next = Self.queuedResponses.isEmpty
            ? (statusCode: 200, body: Data())
            : Self.queuedResponses.removeFirst()
        Self.lock.unlock()

        guard let response = HTTPURLResponse(
            url: url,
            statusCode: next.statusCode,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json; charset=utf-8"]
        ) else {
            client?.urlProtocol(self, didFailWithError: ApiError.networkError("Failed to build HTTPURLResponse"))
            return
        }

        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: next.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

final class ApiClientTests: XCTestCase {

    private var suiteName: String!
    private var isolatedTokenManager: TokenManager!

    override func setUp() {
        super.setUp()
        ApiClient.shared.resetForTesting()
        StubRecordingURLProtocol.reset()
        suiteName = "blink.apiclient.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        isolatedTokenManager = TokenManager(defaults: defaults, keychainService: suiteName)
    }

    override func tearDown() {
        StubRecordingURLProtocol.reset()
        isolatedTokenManager.clearAll()
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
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

    func testUpdateBaseUrlPersistsNormalizedUrlAndResets() {
        let client = ApiClient(tokenManager: isolatedTokenManager, protocolClasses: [StubRecordingURLProtocol.self])
        client.updateBaseUrl("https://live.example.amazonaws.com/prod")
        XCTAssertEqual(client.currentBaseUrl, "https://live.example.amazonaws.com/prod/")
        XCTAssertEqual(isolatedTokenManager.getApiBaseUrl(), "https://live.example.amazonaws.com/prod/")
        XCTAssertFalse(client.isUsingMockBackend())

        client.resetForTesting()
        XCTAssertEqual(client.currentBaseUrl, ApiClient.placeholderBaseURL)
        XCTAssertTrue(client.isUsingMockBackend())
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

    func testLoginOmitsAuthorizationHeaderAndAuthenticatedEndpointsAttachBearerToken() async throws {
        let client = ApiClient(tokenManager: isolatedTokenManager, protocolClasses: [StubRecordingURLProtocol.self])
        client.setBaseUrlForTesting("https://live.example.amazonaws.com/prod")

        StubRecordingURLProtocol.enqueue(
            statusCode: 200,
            body: #"{"token":"jwt-999","userId":7,"role":"FAN"}"#
        )
        let login = try await client.login(email: "user@example.com", password: "secret")
        XCTAssertEqual(login.token, "jwt-999")
        XCTAssertEqual(login.userId, 7)
        XCTAssertEqual(login.role, "FAN")

        let firstReq = try XCTUnwrap(StubRecordingURLProtocol.requests().first)
        XCTAssertEqual(firstReq.httpMethod, "POST")
        XCTAssertEqual(firstReq.url?.path, "/prod/auth/login")
        XCTAssertNil(firstReq.value(forHTTPHeaderField: "Authorization"))

        isolatedTokenManager.saveSession(token: "my-jwt-token", userId: 7, role: "FAN")

        StubRecordingURLProtocol.enqueue(
            statusCode: 200,
            body: #"{"fanId":7,"displayName":"Alex","esp32MacAddress":"AA:BB:CC:DD:EE:FF","bluetoothName":"ESP32_Command_Node"}"#
        )
        let profile = try await client.getFanProfile()
        XCTAssertEqual(profile.esp32MacAddress, "AA:BB:CC:DD:EE:FF")

        let secondReq = try XCTUnwrap(StubRecordingURLProtocol.requests().last)
        XCTAssertEqual(secondReq.httpMethod, "GET")
        XCTAssertEqual(secondReq.url?.path, "/prod/fan/profile")
        XCTAssertEqual(secondReq.value(forHTTPHeaderField: "Authorization"), "Bearer my-jwt-token")
    }

    func testEmptyBodyAnd204ResponsesSucceedOnUnitEndpoints() async throws {
        let client = ApiClient(tokenManager: isolatedTokenManager, protocolClasses: [StubRecordingURLProtocol.self])
        client.setBaseUrlForTesting("https://live.example.amazonaws.com/prod")
        isolatedTokenManager.saveSession(token: "my-jwt-token", userId: 1, role: "FAN")

        StubRecordingURLProtocol.enqueue(statusCode: 200, body: "")
        let readRes = try await client.markAsRead(notificationId: 10)
        XCTAssertFalse(readRes.message.isEmpty)

        StubRecordingURLProtocol.enqueue(statusCode: 204, body: "")
        let joinRes = try await client.joinWithInviteCode("INVITE-123")
        XCTAssertFalse(joinRes.message.isEmpty)

        StubRecordingURLProtocol.enqueue(statusCode: 204, body: "")
        let unsubRes = try await client.unsubscribe(artistId: 2)
        XCTAssertFalse(unsubRes.message.isEmpty)

        StubRecordingURLProtocol.enqueue(statusCode: 200, body: "{}")
        let forgetRes = try await client.forgetEsp32()
        XCTAssertFalse(forgetRes.message.isEmpty)

        StubRecordingURLProtocol.enqueue(statusCode: 204, body: "")
        let modRes = try await client.submitModerationAction(itemId: 5, action: "REMOVE")
        XCTAssertFalse(modRes.message.isEmpty)

        let paths = StubRecordingURLProtocol.requests().compactMap { $0.url?.path }
        XCTAssertEqual(paths, [
            "/prod/fan/notifications/10/read",
            "/prod/fan/subscriptions/join",
            "/prod/fan/subscriptions/2",
            "/prod/fan/profile/esp32",
            "/prod/admin/moderation/5/action"
        ])
    }

    func testInviteGroupAndAdminAnalyticsEndpointsRouteProperlyAndHandleOmittedArrays() async throws {
        let client = ApiClient(tokenManager: isolatedTokenManager, protocolClasses: [StubRecordingURLProtocol.self])
        client.setBaseUrlForTesting("https://live.example.amazonaws.com/prod")
        isolatedTokenManager.saveSession(token: "my-jwt-token", userId: 2, role: "ARTIST")

        // Omitted/null JSON arrays decode safely to [] instead of throwing decoding errors
        StubRecordingURLProtocol.enqueue(
            statusCode: 200,
            body: #"{"code":"VIP-BACKSTAGE","groupName":"VIP Backstage","description":"Passes","uses":14,"maxUses":20,"expiresAt":"2026-12-20","active":true,"activeEsp32Count":12,"broadcastsSent":11,"averageOpenRatePercent":90,"members":null}"#
        )
        let detail = try await client.getInviteGroupDetail(code: "VIP-BACKSTAGE")
        XCTAssertEqual(detail.code, "VIP-BACKSTAGE")
        XCTAssertTrue(detail.members.isEmpty)
        XCTAssertTrue(detail.monthlyActivity.isEmpty)

        StubRecordingURLProtocol.enqueue(
            statusCode: 200,
            body: #"{"code":"VIP-BACKSTAGE","uses":14,"maxUses":20,"expiresAt":"2026-12-20","active":false}"#
        )
        let toggled = try await client.updateInviteCodeStatus(code: "VIP-BACKSTAGE", active: false)
        XCTAssertFalse(toggled.active)

        StubRecordingURLProtocol.enqueue(
            statusCode: 200,
            body: #"{"totalSubscribers":50,"activeEsp32Devices":30,"broadcastsSent":4,"averageOpenRatePercent":80,"fans":null}"#
        )
        let artistAnalytics = try await client.getArtistAnalytics()
        XCTAssertTrue(artistAnalytics.fans.isEmpty)
        XCTAssertTrue(artistAnalytics.monthlyActivity.isEmpty)
        XCTAssertTrue(artistAnalytics.groupActivity.isEmpty)

        StubRecordingURLProtocol.enqueue(
            statusCode: 200,
            body: #"{"totalApprovedArtists":1,"totalFans":50,"totalBroadcasts":4,"totalActiveEsp32s":30,"globalOpenRatePercent":80,"globalMonthlyActivity":null,"approvedArtists":[{"artistId":2,"stageName":"DJ Nova","email":"artist@mock.com","totalSubscribers":50,"activeEsp32Devices":30,"broadcastsSent":4,"averageOpenRatePercent":80,"inviteGroupCount":1,"monthlyActivity":null}]}"#
        )
        let adminAnalytics = try await client.getAdminAnalytics()
        XCTAssertTrue(adminAnalytics.globalMonthlyActivity.isEmpty)
        XCTAssertEqual(adminAnalytics.approvedArtists.count, 1)
        XCTAssertTrue(adminAnalytics.approvedArtists[0].monthlyActivity.isEmpty)
        XCTAssertTrue(adminAnalytics.approvedArtists[0].groupActivity.isEmpty)

        let requests = StubRecordingURLProtocol.requests()
        XCTAssertEqual(requests.map { "\($0.httpMethod ?? "") \($0.url?.path ?? "")" }, [
            "GET /prod/artist/invite-codes/VIP-BACKSTAGE",
            "PATCH /prod/artist/invite-codes/VIP-BACKSTAGE",
            "GET /prod/artist/analytics",
            "GET /prod/admin/analytics"
        ])
    }
}
