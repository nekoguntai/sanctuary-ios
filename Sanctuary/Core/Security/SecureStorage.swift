import Foundation
import CryptoKit

/// Unified secure storage service combining Keychain and UserDefaults
final class SecureStorage {
    /// Shared instance
    static let shared = SecureStorage()

    private let keychain = KeychainService.shared
    private let defaults = UserDefaults.standard

    /// Prefix for UserDefaults keys
    private let defaultsPrefix = "sanctuary."

    private init() {}

    // MARK: - Storage Types

    /// Storage location for different data types
    enum StorageType {
        case keychain      // For sensitive data (tokens, passwords)
        case userDefaults  // For non-sensitive preferences
        case encrypted     // For larger data that needs encryption
    }

    // MARK: - Non-Sensitive Data (UserDefaults)

    /// Save a non-sensitive value
    func savePreference<T>(_ value: T, for key: String) where T: Codable {
        let prefixedKey = defaultsPrefix + key
        if let encoded = try? JSONEncoder().encode(value) {
            defaults.set(encoded, forKey: prefixedKey)
        }
    }

    /// Retrieve a non-sensitive value
    func getPreference<T>(_ type: T.Type, for key: String) -> T? where T: Codable {
        let prefixedKey = defaultsPrefix + key
        guard let data = defaults.data(forKey: prefixedKey) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    /// Remove a preference
    func removePreference(for key: String) {
        let prefixedKey = defaultsPrefix + key
        defaults.removeObject(forKey: prefixedKey)
    }

    // MARK: - Specific Preferences

    /// Currently selected network
    var selectedNetwork: Network {
        get { getPreference(Network.self, for: "selectedNetwork") ?? .mainnet }
        set { savePreference(newValue, for: "selectedNetwork") }
    }

    /// Auto-lock timeout in seconds
    var autoLockTimeout: TimeInterval {
        get { getPreference(TimeInterval.self, for: "autoLockTimeout") ?? 60 }
        set { savePreference(newValue, for: "autoLockTimeout") }
    }

    /// Whether onboarding is complete
    var isOnboardingComplete: Bool {
        get { getPreference(Bool.self, for: "onboardingComplete") ?? false }
        set { savePreference(newValue, for: "onboardingComplete") }
    }

    /// User's preferred currency
    var preferredCurrency: String {
        get { getPreference(String.self, for: "preferredCurrency") ?? "USD" }
        set { savePreference(newValue, for: "preferredCurrency") }
    }

    /// User's preferred theme
    var preferredTheme: String? {
        get { getPreference(String.self, for: "preferredTheme") }
        set {
            if let newValue {
                savePreference(newValue, for: "preferredTheme")
            } else {
                removePreference(for: "preferredTheme")
            }
        }
    }

    /// Whether to show amounts in BTC or sats
    var showAmountsInBTC: Bool {
        get { getPreference(Bool.self, for: "showAmountsInBTC") ?? false }
        set { savePreference(newValue, for: "showAmountsInBTC") }
    }

    /// Last background time (for auto-lock)
    var lastBackgroundTime: Date? {
        get { getPreference(Date.self, for: "lastBackgroundTime") }
        set {
            if let newValue {
                savePreference(newValue, for: "lastBackgroundTime")
            } else {
                removePreference(for: "lastBackgroundTime")
            }
        }
    }

    // MARK: - Device Info

    /// Generate or retrieve device identifier
    var deviceIdentifier: String {
        if let existing = try? keychain.retrieve(for: .deviceIdentifier) {
            return existing
        }

        let newId = UUID().uuidString
        try? keychain.save(newId, for: .deviceIdentifier)
        return newId
    }

    // MARK: - Encrypted Storage

    /// Encryption key for local data (derived from device identifier)
    private var encryptionKey: SymmetricKey {
        let keyData = deviceIdentifier.data(using: .utf8)!
        let hash = SHA256.hash(data: keyData)
        return SymmetricKey(data: hash)
    }

    /// Encrypt and save data
    func saveEncrypted(_ data: Data, for key: String) throws {
        let sealedBox = try AES.GCM.seal(data, using: encryptionKey)
        guard let combined = sealedBox.combined else {
            throw SecureStorageError.encryptionFailed
        }
        try keychain.save(combined, for: "encrypted.\(key)")
    }

    /// Retrieve and decrypt data
    func getEncrypted(for key: String) throws -> Data? {
        guard let combined = try keychain.retrieveData(for: "encrypted.\(key)") else {
            return nil
        }

        let sealedBox = try AES.GCM.SealedBox(combined: combined)
        return try AES.GCM.open(sealedBox, using: encryptionKey)
    }

    /// Remove encrypted data
    func removeEncrypted(for key: String) throws {
        try keychain.delete(for: "encrypted.\(key)")
    }

    // MARK: - Clear All Data

    /// Clear all stored data (for logout)
    func clearAllData() {
        // Clear keychain
        try? keychain.deleteAll()

        // Clear UserDefaults with our prefix
        let allKeys = defaults.dictionaryRepresentation().keys
        for key in allKeys where key.hasPrefix(defaultsPrefix) {
            defaults.removeObject(forKey: key)
        }

        defaults.synchronize()
    }

    /// Clear only authentication data
    func clearAuthData() {
        keychain.clearAuthData()
    }
}

// MARK: - Errors

enum SecureStorageError: LocalizedError {
    case encryptionFailed
    case decryptionFailed
    case dataCorrupted

    var errorDescription: String? {
        switch self {
        case .encryptionFailed:
            return "Failed to encrypt data"
        case .decryptionFailed:
            return "Failed to decrypt data"
        case .dataCorrupted:
            return "Stored data is corrupted"
        }
    }
}
