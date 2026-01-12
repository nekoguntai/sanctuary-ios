import Foundation

/// App-wide constants
enum Constants {
    /// App configuration
    enum App {
        static let name = "Sanctuary"
        static let bundleId = "com.sanctuary.wallet"
        static let minIOSVersion = "17.0"
    }

    /// Network configuration
    enum Network {
        static let defaultTimeout: TimeInterval = 30
        static let uploadTimeout: TimeInterval = 60
        static let maxRetryAttempts = 3
        static let retryBaseDelay: TimeInterval = 1.0
        static let retryMaxDelay: TimeInterval = 30.0
    }

    /// Security configuration
    enum Security {
        static let passcodeLength = 6
        static let maxFailedAttempts = 5
        static let lockoutDuration: TimeInterval = 300 // 5 minutes
        static let defaultAutoLockTimeout: TimeInterval = 60 // 1 minute
        static let clipboardClearDelay: TimeInterval = 60 // 1 minute
    }

    /// Bitcoin configuration
    enum Bitcoin {
        static let satsPerBTC: Int64 = 100_000_000
        static let maxSupply: Int64 = 21_000_000 * satsPerBTC
        static let dustLimit: Int64 = 546 // sats
        static let minFeeRate: Double = 1.0 // sat/vB
    }

    /// UI configuration
    enum UI {
        static let animationDuration: Double = 0.3
        static let cornerRadius: CGFloat = 12
        static let defaultPadding: CGFloat = 16
        static let smallPadding: CGFloat = 8
        static let largePadding: CGFloat = 24
    }

    /// Cache configuration
    enum Cache {
        static let permissionRefreshInterval: TimeInterval = 300 // 5 minutes
        static let priceRefreshInterval: TimeInterval = 60 // 1 minute
        static let walletRefreshInterval: TimeInterval = 30 // 30 seconds
    }

    /// Feature flags
    enum Features {
        static let enableTestnet = true
        static let enableSignet = true
        static let enableDebugMenu: Bool = {
            #if DEBUG
            return true
            #else
            return false
            #endif
        }()
    }
}

/// Notification names used in the app
extension Notification.Name {
    // Auth
    static let userDidLogin = Notification.Name("userDidLogin")
    static let userDidLogout = Notification.Name("userDidLogout")
    static let sessionExpired = Notification.Name("sessionExpired")

    // Wallet
    static let walletDidSync = Notification.Name("walletDidSync")
    static let balanceDidChange = Notification.Name("balanceDidChange")
    static let newTransactionReceived = Notification.Name("newTransactionReceived")

    // Permissions
    static let permissionsDidUpdate = Notification.Name("permissionsDidUpdate")

    // Network
    static let networkStatusChanged = Notification.Name("networkStatusChanged")
}
