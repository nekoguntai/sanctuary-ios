import Foundation

/// Label type
enum LabelType: String, Codable, CaseIterable {
    case address
    case transaction
    case utxo
    case wallet

    var displayName: String {
        switch self {
        case .address:
            return "Address"
        case .transaction:
            return "Transaction"
        case .utxo:
            return "UTXO"
        case .wallet:
            return "Wallet"
        }
    }

    var iconName: String {
        switch self {
        case .address:
            return "at"
        case .transaction:
            return "arrow.left.arrow.right"
        case .utxo:
            return "bitcoinsign.circle"
        case .wallet:
            return "wallet.pass"
        }
    }
}

/// Wallet label model (renamed from Label to avoid SwiftUI conflict)
struct WalletLabel: Codable, Identifiable {
    let id: UUID
    let walletId: UUID
    let type: LabelType
    let ref: String // address, txid, or utxo outpoint
    let label: String
    let createdAt: Date
    let updatedAt: Date
}

/// Create label request
struct CreateLabelRequest: Encodable {
    let type: LabelType
    let ref: String
    let label: String
}

/// Update label request
struct UpdateLabelRequest: Encodable {
    let label: String
}

/// Labels list response
struct LabelsResponse: Decodable {
    let labels: [WalletLabel]
    let total: Int
}
