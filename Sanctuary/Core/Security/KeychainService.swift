import Foundation
import Security

/// Service for secure storage using iOS Keychain
final class KeychainService {
    /// Shared instance
    static let shared = KeychainService()

    /// Service identifier for keychain items
    private let service = "com.sanctuary.wallet"

    /// Access group for shared keychain (if needed)
    private let accessGroup: String? = nil

    private init() {}

    // MARK: - Keychain Keys

    enum Key: String {
        case accessToken = "sanctuary.auth.accessToken"
        case refreshToken = "sanctuary.auth.refreshToken"
        case gatewayURL = "sanctuary.config.gatewayURL"
        case userId = "sanctuary.auth.userId"
        case passcodeHash = "sanctuary.security.passcodeHash"
        case biometricEnabled = "sanctuary.security.biometricEnabled"
        case deviceIdentifier = "sanctuary.device.identifier"
    }

    // MARK: - Generic Operations

    /// Save a string value to keychain
    func save(_ value: String, for key: Key) throws {
        guard let data = value.data(using: .utf8) else {
            throw KeychainError.encodingFailed
        }
        try save(data, for: key.rawValue)
    }

    /// Save data to keychain
    func save(_ data: Data, for key: String) throws {
        // Delete existing item first
        try? delete(for: key)

        var query = baseQuery(for: key)
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly

        let status = SecItemAdd(query as CFDictionary, nil)

        guard status == errSecSuccess else {
            throw KeychainError.saveFailed(status)
        }
    }

    /// Retrieve a string value from keychain
    func retrieve(for key: Key) throws -> String? {
        guard let data = try retrieveData(for: key.rawValue) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    /// Retrieve data from keychain
    func retrieveData(for key: String) throws -> Data? {
        var query = baseQuery(for: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        switch status {
        case errSecSuccess:
            return result as? Data
        case errSecItemNotFound:
            return nil
        default:
            throw KeychainError.retrieveFailed(status)
        }
    }

    /// Delete a keychain item
    func delete(for key: Key) throws {
        try delete(for: key.rawValue)
    }

    /// Delete a keychain item by raw key
    func delete(for key: String) throws {
        let query = baseQuery(for: key)
        let status = SecItemDelete(query as CFDictionary)

        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.deleteFailed(status)
        }
    }

    /// Delete all keychain items for this app
    func deleteAll() throws {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service
        ]

        if let accessGroup {
            query[kSecAttrAccessGroup as String] = accessGroup
        }

        let status = SecItemDelete(query as CFDictionary)

        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.deleteFailed(status)
        }
    }

    // MARK: - Typed Accessors

    /// Save access token
    func saveAccessToken(_ token: String) throws {
        try save(token, for: .accessToken)
    }

    /// Get access token
    func getAccessToken() -> String? {
        try? retrieve(for: .accessToken)
    }

    /// Save refresh token
    func saveRefreshToken(_ token: String) throws {
        try save(token, for: .refreshToken)
    }

    /// Get refresh token
    func getRefreshToken() -> String? {
        try? retrieve(for: .refreshToken)
    }

    /// Save gateway URL
    func saveGatewayURL(_ url: URL) throws {
        try save(url.absoluteString, for: .gatewayURL)
    }

    /// Get gateway URL
    func getGatewayURL() -> URL? {
        guard let urlString = try? retrieve(for: .gatewayURL) else {
            return nil
        }
        return URL(string: urlString)
    }

    /// Save user ID
    func saveUserId(_ userId: UUID) throws {
        try save(userId.uuidString, for: .userId)
    }

    /// Get user ID
    func getUserId() -> UUID? {
        guard let idString = try? retrieve(for: .userId) else {
            return nil
        }
        return UUID(uuidString: idString)
    }

    /// Save passcode hash
    func savePasscodeHash(_ hash: String) throws {
        try save(hash, for: .passcodeHash)
    }

    /// Get passcode hash
    func getPasscodeHash() -> String? {
        try? retrieve(for: .passcodeHash)
    }

    /// Save biometric enabled status
    func saveBiometricEnabled(_ enabled: Bool) throws {
        try save(enabled ? "1" : "0", for: .biometricEnabled)
    }

    /// Get biometric enabled status
    func isBiometricEnabled() -> Bool {
        (try? retrieve(for: .biometricEnabled)) == "1"
    }

    /// Clear all auth-related data
    func clearAuthData() {
        try? delete(for: .accessToken)
        try? delete(for: .refreshToken)
        try? delete(for: .userId)
    }

    // MARK: - Private Helpers

    private func baseQuery(for key: String) -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]

        if let accessGroup {
            query[kSecAttrAccessGroup as String] = accessGroup
        }

        return query
    }
}

// MARK: - Errors

enum KeychainError: LocalizedError {
    case encodingFailed
    case saveFailed(OSStatus)
    case retrieveFailed(OSStatus)
    case deleteFailed(OSStatus)

    var errorDescription: String? {
        switch self {
        case .encodingFailed:
            return "Failed to encode data for keychain storage"
        case .saveFailed(let status):
            return "Failed to save to keychain (status: \(status))"
        case .retrieveFailed(let status):
            return "Failed to retrieve from keychain (status: \(status))"
        case .deleteFailed(let status):
            return "Failed to delete from keychain (status: \(status))"
        }
    }
}
