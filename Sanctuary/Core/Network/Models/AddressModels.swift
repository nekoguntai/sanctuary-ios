import Foundation

/// Address type
enum AddressType: String, Codable {
    case receive
    case change

    var displayName: String {
        switch self {
        case .receive:
            return "Receive"
        case .change:
            return "Change"
        }
    }
}

/// Bitcoin address model
struct Address: Codable, Identifiable {
    let id: UUID
    let walletId: UUID
    let address: String
    let addressType: AddressType
    let derivationPath: String?
    let index: Int
    let isUsed: Bool
    let balance: Int64
    let transactionCount: Int
    let label: String?
    let createdAt: Date

    /// Short version of the address for display
    var shortAddress: String {
        guard address.count > 12 else { return address }
        let prefix = address.prefix(6)
        let suffix = address.suffix(6)
        return "\(prefix)...\(suffix)"
    }
}

/// Generate address request
struct GenerateAddressRequest: Encodable {
    let type: AddressType
    let label: String?

    init(type: AddressType = .receive, label: String? = nil) {
        self.type = type
        self.label = label
    }
}

/// Generate address response
struct GenerateAddressResponse: Decodable {
    let address: Address
}

/// Addresses list response
struct AddressesResponse: Decodable {
    let addresses: [Address]
    let total: Int
}
