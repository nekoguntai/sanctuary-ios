import Foundation

// MARK: - Login

/// Login request body
struct LoginRequest: Encodable {
    let username: String
    let password: String
    let deviceName: String?
    let deviceType: String = "ios"

    init(username: String, password: String, deviceName: String? = nil) {
        self.username = username
        self.password = password
        self.deviceName = deviceName ?? UIDevice.current.name
    }
}

/// Login response - can be either direct login or 2FA required
struct LoginResponse: Decodable {
    // Direct login success
    let accessToken: String?
    let refreshToken: String?
    let expiresIn: Int?
    let user: User?

    // 2FA required
    let requires2FA: Bool?
    let tempToken: String?

    /// Whether 2FA is required
    var requiresTwoFactor: Bool {
        requires2FA == true && tempToken != nil
    }

    /// Whether login was successful (no 2FA needed)
    var isSuccess: Bool {
        accessToken != nil && refreshToken != nil && user != nil
    }
}

/// 2FA verification request
struct TwoFactorRequest: Encodable {
    let tempToken: String
    let code: String
}

/// 2FA verification response (same as successful login)
struct TwoFactorResponse: Decodable {
    // Server returns "token" for access token (not "accessToken")
    let token: String?
    let refreshToken: String?
    let expiresIn: Int?
    let user: User?
}

// MARK: - Token Refresh

/// Refresh token request
struct RefreshRequest: Encodable {
    let refreshToken: String
}

/// Refresh token response
struct RefreshResponse: Decodable {
    let accessToken: String
    let refreshToken: String?
    let expiresIn: Int
}

// MARK: - User

/// User model
struct User: Codable, Identifiable {
    let id: UUID
    let username: String
    let email: String?
    let displayName: String?
    let createdAt: Date?
    let lastLoginAt: Date?
    let preferences: UserPreferences?

    var effectiveDisplayName: String {
        displayName ?? username
    }

    /// Created date with fallback
    var effectiveCreatedAt: Date {
        createdAt ?? Date()
    }
}

/// User preferences
struct UserPreferences: Codable {
    let currency: String?
    let theme: String?
    let notifications: NotificationPreferences?

    /// Currency with fallback to USD
    var effectiveCurrency: String {
        currency ?? "USD"
    }

    init(
        currency: String? = "USD",
        theme: String? = nil,
        notifications: NotificationPreferences? = nil
    ) {
        self.currency = currency
        self.theme = theme
        self.notifications = notifications
    }
}

/// Notification preferences
struct NotificationPreferences: Codable {
    let transactionReceived: Bool?
    let transactionConfirmed: Bool?
    let priceAlerts: Bool?

    init(
        transactionReceived: Bool? = true,
        transactionConfirmed: Bool? = true,
        priceAlerts: Bool? = false
    ) {
        self.transactionReceived = transactionReceived
        self.transactionConfirmed = transactionConfirmed
        self.priceAlerts = priceAlerts
    }
}

// MARK: - Update Preferences

/// Update preferences request
struct UpdatePreferencesRequest: Encodable {
    let currency: String?
    let theme: String?
    let notifications: NotificationPreferences?
}

// MARK: - UIDevice Extension

#if canImport(UIKit)
import UIKit
#endif
