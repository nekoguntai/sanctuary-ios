import Foundation
import SwiftUI

/// Central app state management
@MainActor
@Observable
final class AppState {
    /// Shared instance
    static let shared = AppState()

    // MARK: - Authentication State

    /// Whether the user is authenticated with the gateway
    var isAuthenticated: Bool {
        SessionManager.shared.isAuthenticated
    }

    /// Whether the app is locked (requires biometric/passcode)
    var isLocked: Bool = true

    /// Whether onboarding is complete (stored for observability)
    private(set) var isOnboardingComplete: Bool = false

    /// The currently logged in user
    var currentUser: User? {
        SessionManager.shared.currentUser
    }

    // MARK: - Configuration State

    /// The configured gateway URL
    var gatewayURL: URL? {
        KeychainService.shared.getGatewayURL()
    }

    /// Selected network (mainnet/testnet/signet)
    var selectedNetwork: Network {
        get { SecureStorage.shared.selectedNetwork }
        set { SecureStorage.shared.selectedNetwork = newValue }
    }

    // MARK: - UI State

    /// Current root view to display
    var currentRootView: AppRootViewType {
        if !isOnboardingComplete || gatewayURL == nil {
            return .onboarding
        }
        if !isAuthenticated {
            return .login
        }
        if isLocked {
            return .lock
        }
        return .main
    }

    /// Whether to show jailbreak warning
    var shouldShowJailbreakWarning: Bool = false

    /// Detected security issues
    var securityIssues: JailbreakDetection.DetectionResult?

    // MARK: - Initialization

    private init() {
        // Load onboarding state from storage
        isOnboardingComplete = SecureStorage.shared.isOnboardingComplete

        // Don't unlock if not authenticated
        if !isAuthenticated {
            isLocked = true
        }
    }

    // MARK: - Actions

    /// Unlock the app (after biometric/passcode auth)
    func unlock() {
        isLocked = false
    }

    /// Lock the app
    func lock() {
        isLocked = true
    }

    /// Complete onboarding
    func completeOnboarding() {
        SecureStorage.shared.isOnboardingComplete = true
        isOnboardingComplete = true
    }

    /// Reset onboarding (for logout)
    func resetOnboarding() {
        SecureStorage.shared.isOnboardingComplete = false
        isOnboardingComplete = false
    }

    /// Perform security check on launch
    func performSecurityCheck() {
        let result = JailbreakDetection.shared.performSecurityCheck()
        securityIssues = result

        if result.shouldWarnUser && !JailbreakDetection.shared.hasUserDismissedWarning {
            shouldShowJailbreakWarning = true
        }
    }

    /// Dismiss security warning
    func dismissSecurityWarning() {
        shouldShowJailbreakWarning = false
        JailbreakDetection.shared.hasUserDismissedWarning = true
    }

    /// Handle app going to background
    func didEnterBackground() {
        SecureStorage.shared.lastBackgroundTime = Date()
    }

    /// Handle app coming to foreground
    func willEnterForeground() {
        // Check if we should auto-lock
        if let backgroundTime = SecureStorage.shared.lastBackgroundTime {
            let elapsed = Date().timeIntervalSince(backgroundTime)
            if elapsed > SecureStorage.shared.autoLockTimeout {
                lock()
            }
        }

        SecureStorage.shared.lastBackgroundTime = nil
    }

    /// Logout and reset state
    func logout() async {
        await SessionManager.shared.logout()
        PermissionManager.shared.clearCache()
        lock()
    }
}

// MARK: - Root View Types

enum AppRootViewType {
    case onboarding
    case login
    case lock
    case main
}
