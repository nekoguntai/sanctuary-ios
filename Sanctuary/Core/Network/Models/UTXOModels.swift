import Foundation

/// Unspent Transaction Output (UTXO)
struct UTXO: Codable, Identifiable {
    let id: String
    let walletId: UUID
    let txid: String
    let vout: Int
    let address: String
    let amount: Int64
    let confirmations: Int
    let blockHeight: Int?
    let scriptPubKey: String?
    let isSpent: Bool
    let isLocked: Bool
    let label: String?
    let derivationPath: String?

    /// Whether this UTXO is confirmed (1+ confirmations)
    var isConfirmed: Bool {
        confirmations > 0
    }

    /// Whether this UTXO is spendable (confirmed and not locked)
    var isSpendable: Bool {
        isConfirmed && !isLocked && !isSpent
    }

    /// Outpoint string (txid:vout)
    var outpoint: String {
        "\(txid):\(vout)"
    }
}

/// UTXOs list response
struct UTXOsResponse: Decodable {
    let utxos: [UTXO]
    let total: Int
    let totalAmount: Int64
}

/// UTXO selection for coin control
struct UTXOSelection {
    var selectedUTXOs: Set<String> // outpoint strings
    var totalSelected: Int64

    init() {
        self.selectedUTXOs = []
        self.totalSelected = 0
    }

    mutating func toggle(_ utxo: UTXO) {
        if selectedUTXOs.contains(utxo.outpoint) {
            selectedUTXOs.remove(utxo.outpoint)
            totalSelected -= utxo.amount
        } else {
            selectedUTXOs.insert(utxo.outpoint)
            totalSelected += utxo.amount
        }
    }

    func isSelected(_ utxo: UTXO) -> Bool {
        selectedUTXOs.contains(utxo.outpoint)
    }
}
