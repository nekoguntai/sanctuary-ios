import Foundation
import IOSSecuritySuite

/// Service for detecting compromised (jailbroken) devices
final class JailbreakDetection {
    /// Shared instance
    static let shared = JailbreakDetection()

    private init() {}

    // MARK: - Detection Results

    /// Result of jailbreak detection
    struct DetectionResult {
        let isJailbroken: Bool
        let detectedThreats: [Threat]
        let shouldWarnUser: Bool

        /// Threats that were detected
        enum Threat: String, CaseIterable {
            case jailbroken = "Jailbreak"
            case debugger = "Debugger Attached"
            case simulator = "Simulator"
            case reverseEngineering = "Reverse Engineering Tools"

            var warningMessage: String {
                switch self {
                case .jailbroken:
                    return "This device appears to be jailbroken. Your wallet data may be at risk."
                case .debugger:
                    return "A debugger is attached to this app."
                case .simulator:
                    return "Running on a simulator. This is only for testing purposes."
                case .reverseEngineering:
                    return "Reverse engineering tools detected on this device."
                }
            }
        }

        /// Combined warning message
        var warningMessage: String {
            if detectedThreats.isEmpty {
                return "No security issues detected"
            }
            return detectedThreats.map { $0.warningMessage }.joined(separator: "\n")
        }
    }

    // MARK: - Detection Methods

    /// Perform full security check
    func performSecurityCheck() -> DetectionResult {
        var threats: [DetectionResult.Threat] = []

        // Check for jailbreak
        if IOSSecuritySuite.amIJailbroken() {
            threats.append(.jailbroken)
        }

        // Check for debugger
        if IOSSecuritySuite.amIDebugged() {
            threats.append(.debugger)
        }

        // Check for simulator
        #if targetEnvironment(simulator)
        threats.append(.simulator)
        #endif

        // Check for reverse engineering tools
        if IOSSecuritySuite.amIReverseEngineered() {
            threats.append(.reverseEngineering)
        }

        let isJailbroken = threats.contains(.jailbroken)

        // Only warn user for actual security threats (not simulator in debug)
        #if DEBUG
        let shouldWarn = isJailbroken
        #else
        let shouldWarn = !threats.isEmpty
        #endif

        return DetectionResult(
            isJailbroken: isJailbroken,
            detectedThreats: threats,
            shouldWarnUser: shouldWarn
        )
    }

    /// Quick jailbreak check only
    func isJailbroken() -> Bool {
        IOSSecuritySuite.amIJailbroken()
    }

    /// Check if running in simulator
    var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }

    /// Check if debugger is attached
    func isDebugged() -> Bool {
        IOSSecuritySuite.amIDebugged()
    }

    // MARK: - App Integrity

    /// Verify app integrity hasn't been tampered with
    func verifyAppIntegrity() -> Bool {
        // Basic check - the app is running and hasn't crashed
        // More advanced checks would require bundle ID verification
        // which requires proper setup with the specific bundle ID
        !IOSSecuritySuite.amIJailbroken()
    }

    // MARK: - Denial Checking

    /// Check if we should deny access based on security status
    func shouldDenyAccess() -> Bool {
        // We only warn, never deny - users should be able to use on jailbroken devices
        // This is a philosophical choice for Bitcoin wallets
        false
    }
}

// MARK: - User Warning

extension JailbreakDetection {
    /// Key for storing whether user has dismissed the warning
    private static let warningDismissedKey = "jailbreakWarningDismissed"

    /// Whether user has dismissed the jailbreak warning
    var hasUserDismissedWarning: Bool {
        get { UserDefaults.standard.bool(forKey: Self.warningDismissedKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.warningDismissedKey) }
    }

    /// Reset warning dismissal (for testing)
    func resetWarningDismissal() {
        UserDefaults.standard.removeObject(forKey: Self.warningDismissedKey)
    }
}
