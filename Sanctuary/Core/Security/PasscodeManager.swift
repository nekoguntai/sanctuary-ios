import Foundation
import CryptoKit

/// Manages app passcode for authentication fallback
final class PasscodeManager {
    /// Shared instance
    static let shared = PasscodeManager()

    private let keychain = KeychainService.shared

    /// Passcode length
    static let passcodeLength = 6

    /// Maximum failed attempts before lockout
    static let maxFailedAttempts = 5

    /// Lockout duration in seconds
    static let lockoutDuration: TimeInterval = 300 // 5 minutes

    private init() {}

    // MARK: - State

    /// Whether a passcode is set
    var isPasscodeSet: Bool {
        keychain.getPasscodeHash() != nil
    }

    /// Current failed attempt count
    var failedAttempts: Int {
        get { UserDefaults.standard.integer(forKey: "passcode.failedAttempts") }
        set { UserDefaults.standard.set(newValue, forKey: "passcode.failedAttempts") }
    }

    /// Lockout end time
    var lockoutEndTime: Date? {
        get {
            let timestamp = UserDefaults.standard.double(forKey: "passcode.lockoutEndTime")
            return timestamp > 0 ? Date(timeIntervalSince1970: timestamp) : nil
        }
        set {
            if let newValue {
                UserDefaults.standard.set(newValue.timeIntervalSince1970, forKey: "passcode.lockoutEndTime")
            } else {
                UserDefaults.standard.removeObject(forKey: "passcode.lockoutEndTime")
            }
        }
    }

    /// Whether currently locked out
    var isLockedOut: Bool {
        guard let endTime = lockoutEndTime else { return false }
        return Date() < endTime
    }

    /// Remaining lockout time in seconds
    var remainingLockoutTime: TimeInterval {
        guard let endTime = lockoutEndTime else { return 0 }
        return max(0, endTime.timeIntervalSinceNow)
    }

    // MARK: - Passcode Management

    /// Set a new passcode
    func setPasscode(_ passcode: String) throws {
        guard passcode.count == Self.passcodeLength,
              passcode.allSatisfy({ $0.isNumber }) else {
            throw PasscodeError.invalidFormat
        }

        let hash = hashPasscode(passcode)
        try keychain.savePasscodeHash(hash)

        // Reset failed attempts
        failedAttempts = 0
        lockoutEndTime = nil
    }

    /// Verify a passcode
    func verifyPasscode(_ passcode: String) -> Bool {
        // Check lockout
        guard !isLockedOut else {
            return false
        }

        guard let storedHash = keychain.getPasscodeHash() else {
            return false
        }

        let inputHash = hashPasscode(passcode)
        let isCorrect = inputHash == storedHash

        if isCorrect {
            // Reset failed attempts on success
            failedAttempts = 0
            lockoutEndTime = nil
        } else {
            // Increment failed attempts
            failedAttempts += 1

            if failedAttempts >= Self.maxFailedAttempts {
                // Trigger lockout
                lockoutEndTime = Date().addingTimeInterval(Self.lockoutDuration)
            }
        }

        return isCorrect
    }

    /// Change passcode (requires current passcode)
    func changePasscode(from current: String, to new: String) throws {
        guard verifyPasscode(current) else {
            throw PasscodeError.incorrectPasscode
        }

        try setPasscode(new)
    }

    /// Remove passcode
    func removePasscode(_ current: String) throws {
        guard verifyPasscode(current) else {
            throw PasscodeError.incorrectPasscode
        }

        try keychain.delete(for: .passcodeHash)
        failedAttempts = 0
        lockoutEndTime = nil
    }

    /// Clear passcode without verification (for logout)
    func clearPasscode() {
        try? keychain.delete(for: .passcodeHash)
        failedAttempts = 0
        lockoutEndTime = nil
    }

    // MARK: - Private Methods

    private func hashPasscode(_ passcode: String) -> String {
        // Use SHA256 with salt (device identifier)
        let salt = SecureStorage.shared.deviceIdentifier
        let saltedPasscode = passcode + salt
        let data = Data(saltedPasscode.utf8)
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Errors

enum PasscodeError: LocalizedError {
    case invalidFormat
    case incorrectPasscode
    case lockedOut

    var errorDescription: String? {
        switch self {
        case .invalidFormat:
            return "Passcode must be \(PasscodeManager.passcodeLength) digits"
        case .incorrectPasscode:
            return "Incorrect passcode"
        case .lockedOut:
            return "Too many failed attempts. Please try again later."
        }
    }
}
