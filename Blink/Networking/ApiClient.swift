import Foundation

extension Notification.Name {
    static let blinkSessionExpired = Notification.Name("com.vitaminchilled.blink.sessionExpired")
}

enum ApiError: LocalizedError, Equatable {
    case invalidURL
    case httpError(statusCode: Int, message: String)
    case decodingError(String)
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API URL configuration."
        case .httpError(_, let message):
            return message
        case .decodingError(let details):
            return "Failed to decode server response: \(details)"
        case .networkError(let details):
            return "Network error: \(details)"
        }
    }
}

/// Async/await REST client for all 21 Blink endpoints.
/// Automatically routes through `MockBackendURLProtocol` while pointing at `placeholderBaseURL`,
/// and seamlessly switches to live AWS API Gateway traffic when a custom URL is set.
final class ApiClient {

    static let shared = ApiClient()
    static let placeholderBaseURL = "https://api.phoneapp.example.com/prod/"

    private let tokenManager: TokenManager
    private let session: URLSession
    private let lock = NSLock()

    private var overrideBaseUrl: String?
    private var forceMockMode: Bool?

    init(
        tokenManager: TokenManager = .shared,
        protocolClasses: [AnyClass]? = nil
    ) {
        self.tokenManager = tokenManager
        let config = URLSessionConfiguration.default
        if let protocolClasses {
            config.protocolClasses = protocolClasses
        } else {
            config.protocolClasses = [MockBackendURLProtocol.self] + (config.protocolClasses ?? [])
        }
        config.timeoutIntervalForRequest = 20
        self.session = URLSession(configuration: config)
    }

    var defaultBaseUrl: String {
        let infoUrl = (Bundle.main.object(forInfoDictionaryKey: "BLINK_API_BASE_URL") as? String)
            .map(Self.normalizeUrl)
        if let infoUrl, !infoUrl.isEmpty {
            return infoUrl
        }
        return Self.placeholderBaseURL
    }

    var currentBaseUrl: String {
        lock.lock()
        let override = overrideBaseUrl
        lock.unlock()
        if let override {
            return override
        }
        if let saved = tokenManager.getApiBaseUrl() {
            return Self.normalizeUrl(saved)
        }
        return defaultBaseUrl
    }

    func isUsingMockBackend() -> Bool {
        lock.lock()
        let forced = forceMockMode
        let override = overrideBaseUrl
        lock.unlock()

        if let forced {
            return forced
        }
        if let override {
            return override.caseInsensitiveCompare(Self.placeholderBaseURL) == .orderedSame
        }
        return currentBaseUrl.caseInsensitiveCompare(Self.placeholderBaseURL) == .orderedSame
    }

    func updateBaseUrl(_ url: String) {
        let normalized = Self.normalizeUrl(url)
        tokenManager.saveApiBaseUrl(normalized)
        lock.lock()
        overrideBaseUrl = normalized
        lock.unlock()
    }

    func setMockModeForTesting(_ enabled: Bool?) {
        lock.lock()
        forceMockMode = enabled
        lock.unlock()
    }

    func setBaseUrlForTesting(_ url: String) {
        let normalized = Self.normalizeUrl(url)
        lock.lock()
        overrideBaseUrl = normalized
        lock.unlock()
    }

    func resetForTesting() {
        lock.lock()
        overrideBaseUrl = nil
        forceMockMode = nil
        lock.unlock()
        tokenManager.clearApiBaseUrl()
        MockBackendStore.shared.reset()
    }

    static func normalizeUrl(_ url: String) -> String {
        let trimmed = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        return trimmed.hasSuffix("/") ? trimmed : "\(trimmed)/"
    }

    // MARK: - Auth Endpoints

    func login(email: String, password: String) async throws -> LoginResponse {
        try await send(
            method: "POST",
            path: "auth/login",
            body: LoginRequest(email: email, password: password)
        )
    }

    func register(username: String, email: String, password: String, role: String = "FAN") async throws -> LoginResponse {
        try await send(
            method: "POST",
            path: "auth/register",
            body: RegisterRequest(username: username, email: email, password: password, role: role)
        )
    }

    func requestPasswordReset(email: String) async throws -> MessageResponse {
        try await send(
            method: "POST",
            path: "auth/forgot-password",
            body: ForgotPasswordRequest(email: email)
        )
    }

    func resetPassword(email: String, resetCode: String, newPassword: String) async throws -> MessageResponse {
        try await send(
            method: "POST",
            path: "auth/reset-password",
            body: ResetPasswordRequest(email: email, resetCode: resetCode, newPassword: newPassword)
        )
    }

    // MARK: - Fan Profile & ESP32 Endpoints

    func getFanProfile() async throws -> FanProfile {
        try await send(method: "GET", path: "fan/profile")
    }

    func updateEsp32(macAddress: String, bluetoothName: String) async throws -> FanProfile {
        try await send(
            method: "PUT",
            path: "fan/profile/esp32",
            body: Esp32UpdateRequest(macAddress: macAddress, bluetoothName: bluetoothName)
        )
    }

    func forgetEsp32() async throws -> MessageResponse {
        try await executeAllowingEmptyMessage(
            method: "DELETE",
            path: "fan/profile/esp32",
            bodyData: nil,
            fallbackMessage: "ESP32 unpaired"
        )
    }

    // MARK: - Fan Notification Endpoints

    func getNotifications() async throws -> [NotificationItem] {
        try await send(method: "GET", path: "fan/notifications")
    }

    func markAsRead(notificationId: Int) async throws -> MessageResponse {
        try await executeAllowingEmptyMessage(
            method: "PUT",
            path: "fan/notifications/\(notificationId)/read",
            bodyData: nil,
            fallbackMessage: "Marked as read"
        )
    }

    // MARK: - Fan Subscription Endpoints

    func getSubscriptions() async throws -> [ArtistSummary] {
        try await send(method: "GET", path: "fan/subscriptions")
    }

    func joinWithInviteCode(_ code: String) async throws -> MessageResponse {
        let data = try JSONEncoder().encode(InviteCodeRequest(inviteCode: code))
        return try await executeAllowingEmptyMessage(
            method: "POST",
            path: "fan/subscriptions/join",
            bodyData: data,
            fallbackMessage: "Joined artist"
        )
    }

    func unsubscribe(artistId: Int) async throws -> MessageResponse {
        try await executeAllowingEmptyMessage(
            method: "DELETE",
            path: "fan/subscriptions/\(artistId)",
            bodyData: nil,
            fallbackMessage: "Unsubscribed"
        )
    }

    // MARK: - Artist Dashboard Endpoints

    func broadcastNotification(_ request: BroadcastRequest) async throws -> BroadcastResponse {
        try await send(method: "POST", path: "artist/notifications/broadcast", body: request)
    }

    func createInviteCode(
        maxUses: Int = 50,
        expiresInDays: Int = 7,
        groupName: String? = nil,
        description: String? = nil
    ) async throws -> InviteCodeResponse {
        try await send(
            method: "POST",
            path: "artist/invite-codes",
            body: CreateInviteCodeRequest(
                maxUses: maxUses,
                expiresInDays: expiresInDays,
                groupName: groupName,
                description: description
            )
        )
    }

    func getInviteCodes() async throws -> [InviteCodeResponse] {
        try await send(method: "GET", path: "artist/invite-codes")
    }

    func getInviteGroupDetail(code: String) async throws -> InviteGroupDetailResponse {
        let encoded = code.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? code
        return try await send(method: "GET", path: "artist/invite-codes/\(encoded)")
    }

    func updateInviteCodeStatus(code: String, active: Bool) async throws -> InviteCodeResponse {
        let encoded = code.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? code
        return try await send(
            method: "PATCH",
            path: "artist/invite-codes/\(encoded)",
            body: UpdateInviteCodeStatusRequest(active: active)
        )
    }

    func getArtistAnalytics() async throws -> ArtistAnalyticsResponse {
        try await send(method: "GET", path: "artist/analytics")
    }

    // MARK: - Admin Dashboard Endpoints

    func getArtistVerificationQueue() async throws -> [ArtistVerificationItem] {
        try await send(method: "GET", path: "admin/artists/pending")
    }

    func verifyArtist(artistId: Int, approved: Bool, reason: String? = nil) async throws -> ArtistVerificationItem {
        try await send(
            method: "PATCH",
            path: "admin/artists/\(artistId)/verify",
            body: VerifyArtistRequest(approved: approved, reason: reason)
        )
    }

    func getModerationQueue() async throws -> [ModerationItem] {
        try await send(method: "GET", path: "admin/moderation")
    }

    func submitModerationAction(itemId: Int, action: String) async throws -> MessageResponse {
        let data = try JSONEncoder().encode(ModerationActionRequest(action: action))
        return try await executeAllowingEmptyMessage(
            method: "POST",
            path: "admin/moderation/\(itemId)/action",
            bodyData: data,
            fallbackMessage: "Moderation action applied"
        )
    }

    func getBleTelemetry() async throws -> BleTelemetrySummary {
        try await send(method: "GET", path: "admin/telemetry/ble")
    }

    func getAdminAnalytics() async throws -> AdminPlatformAnalytics {
        try await send(method: "GET", path: "admin/analytics")
    }

    // MARK: - Generic HTTP Request Executor

    private func send<ResponseType: Decodable>(
        method: String,
        path: String
    ) async throws -> ResponseType {
        try await execute(method: method, path: path, bodyData: nil)
    }

    private func send<BodyType: Encodable, ResponseType: Decodable>(
        method: String,
        path: String,
        body: BodyType
    ) async throws -> ResponseType {
        let data = try JSONEncoder().encode(body)
        return try await execute(method: method, path: path, bodyData: data)
    }

    private func execute<ResponseType: Decodable>(
        method: String,
        path: String,
        bodyData: Data?
    ) async throws -> ResponseType {
        let data = try await performRawRequest(method: method, path: path, bodyData: bodyData)
        do {
            return try JSONDecoder().decode(ResponseType.self, from: data)
        } catch {
            throw ApiError.decodingError(error.localizedDescription)
        }
    }

    /// Executes endpoints whose live AWS implementation may return 204 No Content or an empty 200 body
    /// (matching Android `Response<Unit>`), while still decoding `MessageResponse` when present.
    private func executeAllowingEmptyMessage(
        method: String,
        path: String,
        bodyData: Data?,
        fallbackMessage: String
    ) async throws -> MessageResponse {
        let data = try await performRawRequest(method: method, path: path, bodyData: bodyData)
        guard !data.isEmpty else {
            return MessageResponse(message: fallbackMessage)
        }
        if let decoded = try? JSONDecoder().decode(MessageResponse.self, from: data) {
            return decoded
        }
        return MessageResponse(message: fallbackMessage)
    }

    private func performRawRequest(
        method: String,
        path: String,
        bodyData: Data?
    ) async throws -> Data {
        let cleanPath = path.hasPrefix("/") ? String(path.dropFirst()) : path
        guard let url = URL(string: currentBaseUrl + cleanPath),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host != nil else {
            throw ApiError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let hasAuthHeader: Bool
        if let token = tokenManager.getToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            hasAuthHeader = true
        } else {
            hasAuthHeader = false
        }
        if let bodyData {
            request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
            request.httpBody = bodyData
        }
        if let mutableRequest = (request as NSURLRequest).mutableCopy() as? NSMutableURLRequest {
            URLProtocol.setProperty(isUsingMockBackend(), forKey: MockBackendURLProtocol.mockModePropertyKey, in: mutableRequest)
            request = mutableRequest as URLRequest
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
        } catch {
            throw ApiError.networkError(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw ApiError.networkError("Non-HTTP response received.")
        }

        guard (200...299).contains(http.statusCode) else {
            if http.statusCode == 401 && hasAuthHeader && !cleanPath.hasPrefix("auth/") {
                NotificationCenter.default.post(name: .blinkSessionExpired, object: nil)
            }
            let serverMsg = (try? JSONDecoder().decode(MessageResponse.self, from: data).message)
                ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
            throw ApiError.httpError(statusCode: http.statusCode, message: serverMsg)
        }

        return data
    }
}
