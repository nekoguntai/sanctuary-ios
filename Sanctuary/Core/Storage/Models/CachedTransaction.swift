import Foundation
import SwiftData

/// Cached transaction for offline viewing
@Model
final class CachedTransaction {
    @Attribute(.unique) var id: UUID
    var txid: String
    var walletId: UUID
    var typeRaw: String
    var statusRaw: String
    var amount: Int64
    var fee: Int64?
    var confirmations: Int
    var blockHeight: Int?
    var blockHash: String?
    var timestamp: Date?
    var receivedAt: Date
    var memo: String?
    var labelsData: Data?

    // Cache metadata
    var cachedAt: Date

    init(
        id: UUID,
        txid: String,
        walletId: UUID,
        typeRaw: String,
        statusRaw: String,
        amount: Int64,
        fee: Int64?,
        confirmations: Int,
        blockHeight: Int?,
        blockHash: String?,
        timestamp: Date?,
        receivedAt: Date,
        memo: String?,
        labelsData: Data?,
        cachedAt: Date = Date()
    ) {
        self.id = id
        self.txid = txid
        self.walletId = walletId
        self.typeRaw = typeRaw
        self.statusRaw = statusRaw
        self.amount = amount
        self.fee = fee
        self.confirmations = confirmations
        self.blockHeight = blockHeight
        self.blockHash = blockHash
        self.timestamp = timestamp
        self.receivedAt = receivedAt
        self.memo = memo
        self.labelsData = labelsData
        self.cachedAt = cachedAt
    }

    convenience init(from transaction: Transaction) {
        var labelsData: Data?
        if let labels = transaction.labels {
            labelsData = try? JSONEncoder().encode(labels)
        }

        self.init(
            id: transaction.id,
            txid: transaction.txid,
            walletId: transaction.walletId,
            typeRaw: transaction.type.rawValue,
            statusRaw: transaction.status.rawValue,
            amount: transaction.amount,
            fee: transaction.fee,
            confirmations: transaction.confirmations,
            blockHeight: transaction.blockHeight,
            blockHash: transaction.blockHash,
            timestamp: transaction.timestamp,
            receivedAt: transaction.receivedAt,
            memo: transaction.memo,
            labelsData: labelsData
        )
    }

    // MARK: - Computed Properties

    var type: TransactionType {
        TransactionType(rawValue: typeRaw) ?? .received
    }

    var status: TransactionStatus {
        TransactionStatus(rawValue: statusRaw) ?? .pending
    }

    var labels: [String]? {
        guard let data = labelsData else { return nil }
        return try? JSONDecoder().decode([String].self, from: data)
    }

    var isIncoming: Bool {
        type == .received
    }

    var isConfirmed: Bool {
        confirmations > 0
    }

    var displayAmount: Int64 {
        isIncoming ? amount : -amount
    }

    /// Short txid for display
    var shortTxid: String {
        guard txid.count > 12 else { return txid }
        let prefix = txid.prefix(8)
        let suffix = txid.suffix(8)
        return "\(prefix)...\(suffix)"
    }

    /// Convert back to API model
    func toTransaction() -> Transaction {
        Transaction(
            id: id,
            txid: txid,
            walletId: walletId,
            type: type,
            status: status,
            amount: amount,
            fee: fee,
            confirmations: confirmations,
            blockHeight: blockHeight,
            blockHash: blockHash,
            timestamp: timestamp,
            receivedAt: receivedAt,
            inputs: nil,
            outputs: nil,
            memo: memo,
            labels: labels
        )
    }
}
