import Foundation
import LocalAuthentication

/// Service for biometric authentication (Face ID / Touch ID)
final class BiometricAuth {
    /// Shared instance
    static let shared = BiometricAuth()

    private let context = LAContext()
    private let keychain = KeychainService.shared

    private init() {}

    // MARK: - Biometric Type

    /// The type of biometric authentication available
    enum BiometricType {
        case none
        case touchID
        case faceID
        case opticID

        var displayName: String {
            switch self {
            case .none:
                return "None"
            case .touchID:
                return "Touch ID"
            case .faceID:
                return "Face ID"
            case .opticID:
                return "Optic ID"
            }
        }

        var iconName: String {
            switch self {
            case .none:
                return "lock"
            case .touchID:
                return "touchid"
            case .faceID:
                return "faceid"
            case .opticID:
                return "opticid"
            }
        }
    }

    // MARK: - Availability

    /// Check what type of biometric is available
    var availableBiometricType: BiometricType {
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return .none
        }

        switch context.biometryType {
        case .touchID:
            return .touchID
        case .faceID:
            return .faceID
        case .opticID:
            return .opticID
        case .none:
            return .none
        @unknown default:
            return .none
        }
    }

    /// Whether biometric authentication is available
    var isBiometricAvailable: Bool {
        availableBiometricType != .none
    }

    /// Whether biometric is enabled by user
    var isBiometricEnabled: Bool {
        keychain.isBiometricEnabled()
    }

    /// Whether we should use biometric (available and enabled)
    var shouldUseBiometric: Bool {
        isBiometricAvailable && isBiometricEnabled
    }

    // MARK: - Authentication

    /// Authenticate using biometrics
    @MainActor
    func authenticate(reason: String = "Unlock Sanctuary") async throws -> Bool {
        let context = LAContext()
        context.localizedFallbackTitle = "Use Passcode"
        context.localizedCancelTitle = "Cancel"

        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            if let error {
                throw BiometricError.notAvailable(error.localizedDescription)
            }
            throw BiometricError.notAvailable("Biometric authentication is not available")
        }

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: reason
            )
            return success
        } catch let laError as LAError {
            throw mapLAError(laError)
        }
    }

    /// Authenticate with fallback to device passcode
    @MainActor
    func authenticateWithFallback(reason: String = "Unlock Sanctuary") async throws -> Bool {
        let context = LAContext()

        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            if let error {
                throw BiometricError.notAvailable(error.localizedDescription)
            }
            throw BiometricError.notAvailable("Authentication is not available")
        }

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: reason
            )
            return success
        } catch let laError as LAError {
            throw mapLAError(laError)
        }
    }

    // MARK: - Enrollment

    /// Enable biometric authentication
    func enableBiometric() throws {
        guard isBiometricAvailable else {
            throw BiometricError.notAvailable("Biometric authentication is not available on this device")
        }
        try keychain.saveBiometricEnabled(true)
    }

    /// Disable biometric authentication
    func disableBiometric() throws {
        try keychain.saveBiometricEnabled(false)
    }

    // MARK: - Private Helpers

    private func mapLAError(_ error: LAError) -> BiometricError {
        switch error.code {
        case .authenticationFailed:
            return .authenticationFailed
        case .userCancel:
            return .userCancelled
        case .userFallback:
            return .userFallback
        case .biometryNotAvailable:
            return .notAvailable("Biometric authentication is not available")
        case .biometryNotEnrolled:
            return .notEnrolled
        case .biometryLockout:
            return .lockedOut
        case .passcodeNotSet:
            return .passcodeNotSet
        default:
            return .unknown(error.localizedDescription)
        }
    }
}

// MARK: - Errors

enum BiometricError: LocalizedError {
    case notAvailable(String)
    case notEnrolled
    case authenticationFailed
    case userCancelled
    case userFallback
    case lockedOut
    case passcodeNotSet
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .notAvailable(let reason):
            return "Biometric authentication not available: \(reason)"
        case .notEnrolled:
            return "No biometric data enrolled. Please set up Face ID or Touch ID in Settings."
        case .authenticationFailed:
            return "Authentication failed"
        case .userCancelled:
            return "Authentication was cancelled"
        case .userFallback:
            return "User chose to use passcode"
        case .lockedOut:
            return "Biometric authentication is locked. Please unlock your device with your passcode."
        case .passcodeNotSet:
            return "Device passcode is not set. Please set a passcode in Settings."
        case .unknown(let reason):
            return "Authentication error: \(reason)"
        }
    }

    /// Whether this error means the user should fall back to passcode
    var shouldFallbackToPasscode: Bool {
        switch self {
        case .userFallback, .authenticationFailed, .lockedOut:
            return true
        default:
            return false
        }
    }
}
