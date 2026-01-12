import Foundation
import SwiftData

/// Cached wallet for offline viewing
@Model
final class CachedWallet {
    @Attribute(.unique) var id: UUID
    var name: String
    var walletDescription: String?
    var networkRaw: String
    var scriptTypeRaw: String
    var walletTypeRaw: String

    // Balance
    var confirmedBalance: Int64
    var unconfirmedBalance: Int64
    var totalBalance: Int64

    // Stats
    var addressCount: Int
    var transactionCount: Int
    var lastSync: Date?
    var createdAt: Date
    var updatedAt: Date

    // Cache metadata
    var cachedAt: Date

    init(
        id: UUID,
        name: String,
        walletDescription: String? = nil,
        networkRaw: String,
        scriptTypeRaw: String,
        walletTypeRaw: String,
        confirmedBalance: Int64,
        unconfirmedBalance: Int64,
        totalBalance: Int64,
        addressCount: Int,
        transactionCount: Int,
        lastSync: Date?,
        createdAt: Date,
        updatedAt: Date,
        cachedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.walletDescription = walletDescription
        self.networkRaw = networkRaw
        self.scriptTypeRaw = scriptTypeRaw
        self.walletTypeRaw = walletTypeRaw
        self.confirmedBalance = confirmedBalance
        self.unconfirmedBalance = unconfirmedBalance
        self.totalBalance = totalBalance
        self.addressCount = addressCount
        self.transactionCount = transactionCount
        self.lastSync = lastSync
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.cachedAt = cachedAt
    }

    convenience init(from wallet: Wallet) {
        self.init(
            id: wallet.id,
            name: wallet.name,
            walletDescription: wallet.description,
            networkRaw: wallet.network.rawValue,
            scriptTypeRaw: wallet.scriptType.rawValue,
            walletTypeRaw: wallet.walletType.rawValue,
            confirmedBalance: wallet.balance.confirmed,
            unconfirmedBalance: wallet.balance.unconfirmed,
            totalBalance: wallet.balance.total,
            addressCount: wallet.addressCount,
            transactionCount: wallet.transactionCount,
            lastSync: wallet.lastSync,
            createdAt: wallet.createdAt,
            updatedAt: wallet.updatedAt
        )
    }

    // MARK: - Computed Properties

    var network: Network {
        Network(rawValue: networkRaw) ?? .mainnet
    }

    var scriptType: ScriptType {
        ScriptType(rawValue: scriptTypeRaw) ?? .p2wpkh
    }

    var walletType: WalletType {
        WalletType(rawValue: walletTypeRaw) ?? .singlesig
    }

    /// Convert back to API model
    func toWallet() -> Wallet {
        Wallet(
            id: id,
            name: name,
            description: walletDescription,
            network: network,
            scriptType: scriptType,
            walletType: walletType,
            balance: WalletBalance(
                confirmed: confirmedBalance,
                unconfirmed: unconfirmedBalance,
                total: totalBalance
            ),
            addressCount: addressCount,
            transactionCount: transactionCount,
            lastSync: lastSync,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}
