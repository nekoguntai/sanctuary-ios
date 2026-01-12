import Foundation
import SwiftData

/// Cached UTXO for offline viewing
@Model
final class CachedUTXO {
    var id: String
    var walletId: UUID
    var txid: String
    var vout: Int
    var address: String
    var amount: Int64
    var confirmations: Int
    var blockHeight: Int?
    var scriptPubKey: String?
    var isSpent: Bool
    var isLocked: Bool
    var label: String?
    var derivationPath: String?

    // Cache metadata
    var cachedAt: Date

    init(
        id: String,
        walletId: UUID,
        txid: String,
        vout: Int,
        address: String,
        amount: Int64,
        confirmations: Int,
        blockHeight: Int?,
        scriptPubKey: String?,
        isSpent: Bool,
        isLocked: Bool,
        label: String?,
        derivationPath: String?,
        cachedAt: Date = Date()
    ) {
        self.id = id
        self.walletId = walletId
        self.txid = txid
        self.vout = vout
        self.address = address
        self.amount = amount
        self.confirmations = confirmations
        self.blockHeight = blockHeight
        self.scriptPubKey = scriptPubKey
        self.isSpent = isSpent
        self.isLocked = isLocked
        self.label = label
        self.derivationPath = derivationPath
        self.cachedAt = cachedAt
    }

    convenience init(from utxo: UTXO) {
        self.init(
            id: utxo.id,
            walletId: utxo.walletId,
            txid: utxo.txid,
            vout: utxo.vout,
            address: utxo.address,
            amount: utxo.amount,
            confirmations: utxo.confirmations,
            blockHeight: utxo.blockHeight,
            scriptPubKey: utxo.scriptPubKey,
            isSpent: utxo.isSpent,
            isLocked: utxo.isLocked,
            label: utxo.label,
            derivationPath: utxo.derivationPath
        )
    }

    // MARK: - Computed Properties

    /// Short txid for display
    var shortTxid: String {
        guard txid.count > 12 else { return txid }
        let prefix = txid.prefix(8)
        let suffix = txid.suffix(8)
        return "\(prefix)...\(suffix)"
    }

    /// Outpoint string (txid:vout)
    var outpoint: String {
        "\(txid):\(vout)"
    }

    /// Whether this UTXO is confirmed
    var isConfirmed: Bool {
        confirmations > 0
    }

    /// Whether this UTXO is spendable
    var isSpendable: Bool {
        isConfirmed && !isLocked && !isSpent
    }

    /// Convert back to API model
    func toUTXO() -> UTXO {
        UTXO(
            id: id,
            walletId: walletId,
            txid: txid,
            vout: vout,
            address: address,
            amount: amount,
            confirmations: confirmations,
            blockHeight: blockHeight,
            scriptPubKey: scriptPubKey,
            isSpent: isSpent,
            isLocked: isLocked,
            label: label,
            derivationPath: derivationPath
        )
    }
}
