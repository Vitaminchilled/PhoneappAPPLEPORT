import Foundation
import Security

/// Thread-safe session & hardware preference store backed by Apple Keychain (for JWT tokens)
/// and UserDefaults (for non-sensitive metadata like role, userId, saved ESP32 identifier, and API URL).
final class TokenManager {

    static let shared = TokenManager()

    private let defaults: UserDefaults
    private let keychainService: String
    private let lock = NSLock()

    private enum Keys {
        static let jwtAccount = "blink.jwt.token"
        static let fallbackToken = "blink.fallback.jwt"
        static let userId = "blink.user.id"
        static let role = "blink.user.role"
        static let savedEsp32Mac = "blink.esp32.mac"
        static let savedEsp32Name = "blink.esp32.name"
        static let apiBaseUrl = "blink.api.baseUrl"
    }

    init(
        defaults: UserDefaults = .standard,
        keychainService: String = "com.vitaminchilled.blink.auth"
    ) {
        self.defaults = defaults
        self.keychainService = keychainService
    }

    // MARK: - Auth Session

    /// Validates whether a stored token is an expired or malformed JWT.
    /// Non-JWT opaque/demo tokens (without '.' segments) are treated as valid while non-empty.
    static func isTokenExpiredOrCorrupted(_ token: String, now: Date = Date()) -> Bool {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        guard trimmed.contains(".") else { return false }

        let segments = trimmed.split(separator: ".", omittingEmptySubsequences: false)
        guard segments.count == 3,
              !segments[0].isEmpty,
              !segments[1].isEmpty,
              !segments[2].isEmpty else {
            return true
        }

        var base64 = String(segments[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = base64.count % 4
        if remainder != 0 {
            base64 += String(repeating: "=", count: 4 - remainder)
        }

        guard let payloadData = Data(base64Encoded: base64),
              let json = try? JSONSerialization.jsonObject(with: payloadData) as? [String: Any] else {
            return true
        }

        if let exp = json["exp"] as? TimeInterval {
            return now.timeIntervalSince1970 >= exp
        }
        if let expInt = json["exp"] as? Int {
            return now.timeIntervalSince1970 >= TimeInterval(expInt)
        }
        return false
    }

    func saveSession(token: String, userId: Int, role: String) {
        lock.lock()
        defer { lock.unlock() }
        saveTokenToKeychain(token)
        defaults.set(userId, forKey: Keys.userId)
        defaults.set(role.uppercased(), forKey: Keys.role)
    }

    func getToken() -> String? {
        lock.lock()
        defer { lock.unlock() }
        if let token = readTokenFromKeychain(), !token.isEmpty {
            return token
        }
        let fallback = defaults.string(forKey: Keys.fallbackToken)
        return (fallback?.isEmpty == false) ? fallback : nil
    }

    func getUserId() -> Int {
        lock.lock()
        defer { lock.unlock() }
        return defaults.integer(forKey: Keys.userId)
    }

    func getRole() -> String? {
        lock.lock()
        defer { lock.unlock() }
        return defaults.string(forKey: Keys.role)
    }

    func isLoggedIn() -> Bool {
        guard let token = getToken() else { return false }
        return !Self.isTokenExpiredOrCorrupted(token)
    }

    /// Clears auth session and paired ESP32 metadata on logout while preserving custom API base URL config
    /// (matching Android `TokenManager.clear()`).
    func clearSession() {
        lock.lock()
        defer { lock.unlock() }
        deleteTokenFromKeychain()
        defaults.removeObject(forKey: Keys.fallbackToken)
        defaults.removeObject(forKey: Keys.userId)
        defaults.removeObject(forKey: Keys.role)
        defaults.removeObject(forKey: Keys.savedEsp32Mac)
        defaults.removeObject(forKey: Keys.savedEsp32Name)
    }

    // MARK: - Saved ESP32 Hardware

    func saveEsp32(macOrIdentifier: String, bluetoothName: String?) {
        lock.lock()
        defer { lock.unlock() }
        defaults.set(macOrIdentifier, forKey: Keys.savedEsp32Mac)
        if let name = bluetoothName, !name.isEmpty {
            defaults.set(name, forKey: Keys.savedEsp32Name)
        } else {
            defaults.removeObject(forKey: Keys.savedEsp32Name)
        }
    }

    func getSavedEsp32Identifier() -> String? {
        lock.lock()
        defer { lock.unlock() }
        let val = defaults.string(forKey: Keys.savedEsp32Mac)
        return (val?.isEmpty == false) ? val : nil
    }

    func getSavedEsp32Name() -> String? {
        lock.lock()
        defer { lock.unlock() }
        return defaults.string(forKey: Keys.savedEsp32Name)
    }

    func clearSavedEsp32() {
        lock.lock()
        defer { lock.unlock() }
        defaults.removeObject(forKey: Keys.savedEsp32Mac)
        defaults.removeObject(forKey: Keys.savedEsp32Name)
    }

    // MARK: - API Base URL Override

    func saveApiBaseUrl(_ url: String) {
        lock.lock()
        defer { lock.unlock() }
        defaults.set(url, forKey: Keys.apiBaseUrl)
    }

    func getApiBaseUrl() -> String? {
        lock.lock()
        defer { lock.unlock() }
        let val = defaults.string(forKey: Keys.apiBaseUrl)
        return (val?.isEmpty == false) ? val : nil
    }

    func clearApiBaseUrl() {
        lock.lock()
        defer { lock.unlock() }
        defaults.removeObject(forKey: Keys.apiBaseUrl)
    }

    func clearAll() {
        clearSession()
        clearSavedEsp32()
        clearApiBaseUrl()
    }

    // MARK: - Keychain Helpers

    private func saveTokenToKeychain(_ token: String) {
        let data = Data(token.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: Keys.jwtAccount
        ]
        SecItemDelete(query as CFDictionary)

        var insertQuery = query
        insertQuery[kSecValueData as String] = data
        insertQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock

        let status = SecItemAdd(insertQuery as CFDictionary, nil)
        if status == errSecSuccess {
            defaults.removeObject(forKey: Keys.fallbackToken)
        } else {
            // Simulator / headless CI without keychain entitlement falls back safely
            defaults.set(token, forKey: Keys.fallbackToken)
        }
    }

    private func readTokenFromKeychain() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: Keys.jwtAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    private func deleteTokenFromKeychain() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: Keys.jwtAccount
        ]
        SecItemDelete(query as CFDictionary)
    }
}
