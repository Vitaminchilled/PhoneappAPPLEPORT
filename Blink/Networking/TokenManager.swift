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
        getToken() != nil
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
