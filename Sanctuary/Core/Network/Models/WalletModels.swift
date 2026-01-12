import Foundation

/// Bitcoin network types
enum Network: String, Codable, CaseIterable {
    case mainnet
    case testnet
    case signet
    case regtest

    var displayName: String {
        switch self {
        case .mainnet:
            return "Mainnet"
        case .testnet:
            return "Testnet"
        case .signet:
            return "Signet"
        case .regtest:
            return "Regtest"
        }
    }

    var isTestNetwork: Bool {
        self != .mainnet
    }
}

/// Bitcoin script types
enum ScriptType: String, Codable, CaseIterable {
    case p2pkh = "p2pkh"
    case p2shP2wpkh = "p2sh-p2wpkh"
    case p2wpkh = "p2wpkh"
    case p2wsh = "p2wsh"
    case p2tr = "p2tr"

    var displayName: String {
        switch self {
        case .p2pkh:
            return "Legacy (P2PKH)"
        case .p2shP2wpkh:
            return "Nested SegWit (P2SH-P2WPKH)"
        case .p2wpkh:
            return "Native SegWit (P2WPKH)"
        case .p2wsh:
            return "Native SegWit (P2WSH)"
        case .p2tr:
            return "Taproot (P2TR)"
        }
    }

    /// Whether this script type supports Taproot features
    var isTaproot: Bool {
        self == .p2tr
    }
}

/// Wallet type
enum WalletType: String, Codable {
    case singlesig
    case multisig
    case watchOnly = "watch_only"

    var displayName: String {
        switch self {
        case .singlesig:
            return "Single Signature"
        case .multisig:
            return "Multi-Signature"
        case .watchOnly:
            return "Watch Only"
        }
    }
}

/// Wallet model
struct Wallet: Codable, Identifiable, Hashable {
    static func == (lhs: Wallet, rhs: Wallet) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    let id: UUID
    let name: String
    let description: String?
    let network: Network
    let scriptType: ScriptType
    let walletType: WalletType
    let balance: WalletBalance
    let addressCount: Int
    let transactionCount: Int
    let lastSync: Date?
    let createdAt: Date
    let updatedAt: Date

    /// The balance confirmed in satoshis
    var confirmedBalance: Int64 {
        balance.confirmed
    }

    /// The unconfirmed balance in satoshis
    var unconfirmedBalance: Int64 {
        balance.unconfirmed
    }

    /// Total balance (confirmed + unconfirmed)
    var totalBalance: Int64 {
        balance.total
    }
}

/// Wallet balance breakdown
struct WalletBalance: Codable {
    let confirmed: Int64
    let unconfirmed: Int64
    let total: Int64
    let immature: Int64?
    let trustedPending: Int64?
    let untrustedPending: Int64?

    init(
        confirmed: Int64,
        unconfirmed: Int64,
        total: Int64? = nil,
        immature: Int64? = nil,
        trustedPending: Int64? = nil,
        untrustedPending: Int64? = nil
    ) {
        self.confirmed = confirmed
        self.unconfirmed = unconfirmed
        self.total = total ?? (confirmed + unconfirmed)
        self.immature = immature
        self.trustedPending = trustedPending
        self.untrustedPending = untrustedPending
    }
}

/// Wallet statistics
struct WalletStats: Codable {
    let walletId: UUID
    let totalReceived: Int64
    let totalSent: Int64
    let transactionCount: Int
    let addressCount: Int
    let utxoCount: Int
    let oldestTransaction: Date?
    let newestTransaction: Date?
}

/// Wallet list response
struct WalletsResponse: Decodable {
    let wallets: [Wallet]
    let total: Int
}

/// Sync wallet response
struct SyncWalletResponse: Decodable {
    let success: Bool
    let newTransactions: Int
    let newAddresses: Int
    let updatedBalance: WalletBalance
}
