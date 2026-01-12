import Foundation

/// Transaction status
enum TransactionStatus: String, Codable {
    case pending
    case confirmed
    case failed

    var displayName: String {
        switch self {
        case .pending:
            return "Pending"
        case .confirmed:
            return "Confirmed"
        case .failed:
            return "Failed"
        }
    }

    var iconName: String {
        switch self {
        case .pending:
            return "clock"
        case .confirmed:
            return "checkmark.circle"
        case .failed:
            return "xmark.circle"
        }
    }
}

/// Transaction type (direction)
enum TransactionType: String, Codable {
    case received
    case sent
    case selfTransfer = "self"

    var displayName: String {
        switch self {
        case .received:
            return "Received"
        case .sent:
            return "Sent"
        case .selfTransfer:
            return "Self Transfer"
        }
    }

    var iconName: String {
        switch self {
        case .received:
            return "arrow.down.left"
        case .sent:
            return "arrow.up.right"
        case .selfTransfer:
            return "arrow.triangle.2.circlepath"
        }
    }
}

/// Transaction model
struct Transaction: Codable, Identifiable {
    let id: UUID
    let txid: String
    let walletId: UUID
    let type: TransactionType
    let status: TransactionStatus
    let amount: Int64
    let fee: Int64?
    let confirmations: Int
    let blockHeight: Int?
    let blockHash: String?
    let timestamp: Date?
    let receivedAt: Date
    let inputs: [TransactionInput]?
    let outputs: [TransactionOutput]?
    let memo: String?
    let labels: [String]?

    /// Whether this is an incoming transaction
    var isIncoming: Bool {
        type == .received
    }

    /// Whether this is confirmed (1+ confirmations)
    var isConfirmed: Bool {
        confirmations > 0
    }

    /// Display amount (positive for received, negative for sent)
    var displayAmount: Int64 {
        isIncoming ? amount : -amount
    }
}

/// Transaction input
struct TransactionInput: Codable, Identifiable {
    let id: String
    let previousTxid: String
    let previousVout: Int
    let address: String?
    let amount: Int64?
    let scriptSig: String?
    let witness: [String]?
    let sequence: UInt32

    enum CodingKeys: String, CodingKey {
        case previousTxid = "txid"
        case previousVout = "vout"
        case address, amount, scriptSig, witness, sequence
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.previousTxid = try container.decode(String.self, forKey: .previousTxid)
        self.previousVout = try container.decode(Int.self, forKey: .previousVout)
        self.address = try container.decodeIfPresent(String.self, forKey: .address)
        self.amount = try container.decodeIfPresent(Int64.self, forKey: .amount)
        self.scriptSig = try container.decodeIfPresent(String.self, forKey: .scriptSig)
        self.witness = try container.decodeIfPresent([String].self, forKey: .witness)
        self.sequence = try container.decodeIfPresent(UInt32.self, forKey: .sequence) ?? 0xFFFFFFFF
        self.id = "\(previousTxid):\(previousVout)"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(previousTxid, forKey: .previousTxid)
        try container.encode(previousVout, forKey: .previousVout)
        try container.encodeIfPresent(address, forKey: .address)
        try container.encodeIfPresent(amount, forKey: .amount)
        try container.encodeIfPresent(scriptSig, forKey: .scriptSig)
        try container.encodeIfPresent(witness, forKey: .witness)
        try container.encode(sequence, forKey: .sequence)
    }
}

/// Transaction output
struct TransactionOutput: Codable, Identifiable {
    let id: String
    let index: Int
    let address: String?
    let amount: Int64
    let scriptPubKey: String?
    let isChange: Bool?
    let isMine: Bool?

    enum CodingKeys: String, CodingKey {
        case index = "n"
        case address, amount = "value", scriptPubKey, isChange, isMine
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.index = try container.decode(Int.self, forKey: .index)
        self.address = try container.decodeIfPresent(String.self, forKey: .address)
        self.amount = try container.decode(Int64.self, forKey: .amount)
        self.scriptPubKey = try container.decodeIfPresent(String.self, forKey: .scriptPubKey)
        self.isChange = try container.decodeIfPresent(Bool.self, forKey: .isChange)
        self.isMine = try container.decodeIfPresent(Bool.self, forKey: .isMine)
        self.id = "\(index)"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(index, forKey: .index)
        try container.encodeIfPresent(address, forKey: .address)
        try container.encode(amount, forKey: .amount)
        try container.encodeIfPresent(scriptPubKey, forKey: .scriptPubKey)
        try container.encodeIfPresent(isChange, forKey: .isChange)
        try container.encodeIfPresent(isMine, forKey: .isMine)
    }
}

/// Transactions list response
struct TransactionsResponse: Decodable {
    let transactions: [Transaction]
    let total: Int
    let page: Int
    let pageSize: Int
}
