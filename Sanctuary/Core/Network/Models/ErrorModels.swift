import Foundation

/// API error types
enum APIError: LocalizedError {
    case invalidResponse
    case unauthorized
    case forbidden(String?, String?)
    case notFound
    case rateLimited
    case serverError(Int)
    case httpError(Int, String?)
    case networkError(Error)
    case decodingError(Error)
    case invalidURL

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid response from server"
        case .unauthorized:
            return "Authentication required"
        case .forbidden(let code, let message):
            if let code {
                return PermissionErrorCode(rawValue: code)?.userMessage ?? message ?? "Access denied"
            }
            return message ?? "Access denied"
        case .notFound:
            return "Resource not found"
        case .rateLimited:
            return "Too many requests. Please try again later."
        case .serverError(let code):
            return "Server error (\(code))"
        case .httpError(let code, let message):
            return message ?? "Request failed (\(code))"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .decodingError(let error):
            return "Failed to parse response: \(error.localizedDescription)"
        case .invalidURL:
            return "Invalid URL"
        }
    }

    /// Extract permission error code if this is a permission-related error
    var permissionErrorCode: PermissionErrorCode? {
        if case .forbidden(let code, _) = self, let code {
            return PermissionErrorCode(rawValue: code)
        }
        return nil
    }
}

/// Standard API error response
struct APIErrorResponse: Codable {
    let error: String?
    let message: String?
    let code: String?
    let details: ErrorDetails?

    struct ErrorDetails: Codable {
        let nextAllowedTime: Date?
        let dailyLimitReset: Date?
        let remainingDaily: Int64?
        let requestedAmount: Int64?
        let maxAllowed: Int64?
        let approvalId: String?
    }
}

/// Permission-specific error codes from the gateway
enum PermissionErrorCode: String, CaseIterable {
    case permissionDenied = "PERMISSION_DENIED"
    case timeRestricted = "TIME_RESTRICTED"
    case locationRestricted = "LOCATION_RESTRICTED"
    case amountExceeded = "AMOUNT_EXCEEDED"
    case dailyLimitExceeded = "DAILY_LIMIT_EXCEEDED"
    case approvalRequired = "APPROVAL_REQUIRED"
    case walletNotAllowed = "WALLET_NOT_ALLOWED"
    case featureDisabled = "FEATURE_DISABLED"

    /// User-friendly message for this error
    var userMessage: String {
        switch self {
        case .permissionDenied:
            return "You don't have permission to perform this action"
        case .timeRestricted:
            return "This action is not available at this time"
        case .locationRestricted:
            return "This action is not available from your location"
        case .amountExceeded:
            return "Amount exceeds your transaction limit"
        case .dailyLimitExceeded:
            return "You've reached your daily spending limit"
        case .approvalRequired:
            return "This transaction requires approval"
        case .walletNotAllowed:
            return "You don't have access to this wallet"
        case .featureDisabled:
            return "This feature is not enabled for your account"
        }
    }

    /// Icon name for displaying this error
    var iconName: String {
        switch self {
        case .permissionDenied:
            return "lock.fill"
        case .timeRestricted:
            return "clock.fill"
        case .locationRestricted:
            return "location.slash.fill"
        case .amountExceeded, .dailyLimitExceeded:
            return "exclamationmark.triangle.fill"
        case .approvalRequired:
            return "person.2.fill"
        case .walletNotAllowed:
            return "wallet.pass.fill"
        case .featureDisabled:
            return "xmark.circle.fill"
        }
    }
}
