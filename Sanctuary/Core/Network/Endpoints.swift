import Foundation

/// API endpoints for the Sanctuary Gateway
enum Endpoint {
    // MARK: - Authentication
    case login
    case verify2FA
    case refresh
    case logout
    case me
    case updatePreferences

    // MARK: - Wallets
    case wallets
    case wallet(id: UUID)
    case walletStats(id: UUID)
    case syncWallet(id: UUID)

    // MARK: - Transactions
    case transactions(walletId: UUID)
    case transaction(walletId: UUID, txId: UUID)

    // MARK: - Addresses
    case addresses(walletId: UUID)
    case generateAddress(walletId: UUID)

    // MARK: - UTXOs
    case utxos(walletId: UUID)

    // MARK: - Labels
    case labels(walletId: UUID)
    case createLabel(walletId: UUID)
    case updateLabel(id: UUID)
    case deleteLabel(id: UUID)

    // MARK: - Bitcoin Network
    case bitcoinStatus
    case fees

    // MARK: - Price
    case price
    case priceHistory

    // MARK: - Push Notifications
    case registerPush
    case unregisterPush
    case pushDevices

    // MARK: - Mobile Permissions
    case mobilePermissions
    case mobilePermissionsForWallet(walletId: UUID)
    case pendingApprovals

    /// The HTTP method for this endpoint
    var method: HTTPMethod {
        switch self {
        case .login, .verify2FA, .refresh, .logout, .registerPush, .unregisterPush,
             .createLabel, .generateAddress, .syncWallet:
            return .post
        case .updatePreferences, .updateLabel:
            return .patch
        case .deleteLabel:
            return .delete
        default:
            return .get
        }
    }

    /// The path component for this endpoint
    var path: String {
        switch self {
        // Auth
        case .login:
            return "auth/login"
        case .verify2FA:
            return "auth/2fa/verify"
        case .refresh:
            return "auth/refresh"
        case .logout:
            return "auth/logout"
        case .me:
            return "auth/me"
        case .updatePreferences:
            return "auth/preferences"

        // Wallets
        case .wallets:
            return "wallets"
        case .wallet(let id):
            return "wallets/\(id.uuidString.lowercased())"
        case .walletStats(let id):
            return "wallets/\(id.uuidString.lowercased())/stats"
        case .syncWallet(let id):
            return "wallets/\(id.uuidString.lowercased())/sync"

        // Transactions
        case .transactions(let walletId):
            return "wallets/\(walletId.uuidString.lowercased())/transactions"
        case .transaction(let walletId, let txId):
            return "wallets/\(walletId.uuidString.lowercased())/transactions/\(txId.uuidString.lowercased())"

        // Addresses
        case .addresses(let walletId):
            return "wallets/\(walletId.uuidString.lowercased())/addresses"
        case .generateAddress(let walletId):
            return "wallets/\(walletId.uuidString.lowercased())/addresses/generate"

        // UTXOs
        case .utxos(let walletId):
            return "wallets/\(walletId.uuidString.lowercased())/utxos"

        // Labels
        case .labels(let walletId):
            return "wallets/\(walletId.uuidString.lowercased())/labels"
        case .createLabel(let walletId):
            return "wallets/\(walletId.uuidString.lowercased())/labels"
        case .updateLabel(let id), .deleteLabel(let id):
            return "labels/\(id.uuidString.lowercased())"

        // Bitcoin
        case .bitcoinStatus:
            return "bitcoin/status"
        case .fees:
            return "bitcoin/fees"

        // Price
        case .price:
            return "price"
        case .priceHistory:
            return "price/history"

        // Push
        case .registerPush:
            return "push/register"
        case .unregisterPush:
            return "push/unregister"
        case .pushDevices:
            return "push/devices"

        // Permissions
        case .mobilePermissions:
            return "mobile/permissions"
        case .mobilePermissionsForWallet(let walletId):
            return "mobile/permissions/\(walletId.uuidString.lowercased())"
        case .pendingApprovals:
            return "mobile/pending-approvals"
        }
    }

    /// Whether this endpoint requires authentication
    var requiresAuth: Bool {
        switch self {
        case .login, .verify2FA:
            return false
        default:
            return true
        }
    }
}

/// HTTP methods supported by the API
enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case patch = "PATCH"
    case put = "PUT"
    case delete = "DELETE"
}
