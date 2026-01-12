import Foundation
import SwiftData

/// Cached address for offline viewing
@Model
final class CachedAddress {
    @Attribute(.unique) var id: UUID
    var walletId: UUID
    var address: String
    var addressTypeRaw: String
    var derivationPath: String?
    var index: Int
    var isUsed: Bool
    var balance: Int64
    var transactionCount: Int
    var label: String?
    var createdAt: Date

    // Cache metadata
    var cachedAt: Date

    init(
        id: UUID,
        walletId: UUID,
        address: String,
        addressTypeRaw: String,
        derivationPath: String?,
        index: Int,
        isUsed: Bool,
        balance: Int64,
        transactionCount: Int,
        label: String?,
        createdAt: Date,
        cachedAt: Date = Date()
    ) {
        self.id = id
        self.walletId = walletId
        self.address = address
        self.addressTypeRaw = addressTypeRaw
        self.derivationPath = derivationPath
        self.index = index
        self.isUsed = isUsed
        self.balance = balance
        self.transactionCount = transactionCount
        self.label = label
        self.createdAt = createdAt
        self.cachedAt = cachedAt
    }

    convenience init(from addr: Address) {
        self.init(
            id: addr.id,
            walletId: addr.walletId,
            address: addr.address,
            addressTypeRaw: addr.addressType.rawValue,
            derivationPath: addr.derivationPath,
            index: addr.index,
            isUsed: addr.isUsed,
            balance: addr.balance,
            transactionCount: addr.transactionCount,
            label: addr.label,
            createdAt: addr.createdAt
        )
    }

    // MARK: - Computed Properties

    var addressType: AddressType {
        AddressType(rawValue: addressTypeRaw) ?? .receive
    }

    /// Short version of the address for display
    var shortAddress: String {
        guard address.count > 12 else { return address }
        let prefix = address.prefix(6)
        let suffix = address.suffix(6)
        return "\(prefix)...\(suffix)"
    }

    /// Convert back to API model
    func toAddress() -> Address {
        Address(
            id: id,
            walletId: walletId,
            address: address,
            addressType: addressType,
            derivationPath: derivationPath,
            index: index,
            isUsed: isUsed,
            balance: balance,
            transactionCount: transactionCount,
            label: label,
            createdAt: createdAt
        )
    }
}
