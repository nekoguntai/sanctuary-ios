import Foundation
import SwiftData

/// SwiftData container configuration for local caching
@MainActor
final class LocalCache {
    static let shared = LocalCache()

    let container: ModelContainer
    let context: ModelContext

    private init() {
        let schema = Schema([
            CachedWallet.self,
            CachedTransaction.self,
            CachedAddress.self,
            CachedUTXO.self
        ])

        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true
        )

        do {
            container = try ModelContainer(for: schema, configurations: configuration)
            context = container.mainContext
        } catch {
            fatalError("Failed to create SwiftData container: \(error)")
        }
    }

    // MARK: - Wallet Operations

    func saveWallets(_ wallets: [Wallet]) {
        for wallet in wallets {
            let cached = CachedWallet(from: wallet)
            context.insert(cached)
        }
        try? context.save()
    }

    func fetchWallets() -> [CachedWallet] {
        let descriptor = FetchDescriptor<CachedWallet>(
            sortBy: [SortDescriptor(\.name)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    func wallet(id: UUID) -> CachedWallet? {
        let descriptor = FetchDescriptor<CachedWallet>(
            predicate: #Predicate { $0.id == id }
        )
        return try? context.fetch(descriptor).first
    }

    // MARK: - Transaction Operations

    func saveTransactions(_ transactions: [Transaction], forWallet walletId: UUID) {
        for tx in transactions {
            let cached = CachedTransaction(from: tx)
            context.insert(cached)
        }
        try? context.save()
    }

    func fetchTransactions(forWallet walletId: UUID, limit: Int = 50) -> [CachedTransaction] {
        let descriptor = FetchDescriptor<CachedTransaction>(
            predicate: #Predicate { $0.walletId == walletId },
            sortBy: [SortDescriptor(\.receivedAt, order: .reverse)]
        )
        var limitedDescriptor = descriptor
        limitedDescriptor.fetchLimit = limit
        return (try? context.fetch(limitedDescriptor)) ?? []
    }

    // MARK: - Address Operations

    func saveAddresses(_ addresses: [Address], forWallet walletId: UUID) {
        for address in addresses {
            let cached = CachedAddress(from: address)
            context.insert(cached)
        }
        try? context.save()
    }

    func fetchAddresses(forWallet walletId: UUID, type: AddressType? = nil) -> [CachedAddress] {
        var descriptor: FetchDescriptor<CachedAddress>

        if let type {
            let typeRaw = type.rawValue
            descriptor = FetchDescriptor<CachedAddress>(
                predicate: #Predicate { $0.walletId == walletId && $0.addressTypeRaw == typeRaw },
                sortBy: [SortDescriptor(\.index, order: .reverse)]
            )
        } else {
            descriptor = FetchDescriptor<CachedAddress>(
                predicate: #Predicate { $0.walletId == walletId },
                sortBy: [SortDescriptor(\.index, order: .reverse)]
            )
        }

        return (try? context.fetch(descriptor)) ?? []
    }

    // MARK: - UTXO Operations

    func saveUTXOs(_ utxos: [UTXO], forWallet walletId: UUID) {
        // Clear existing UTXOs for this wallet first
        let existing = fetchUTXOs(forWallet: walletId)
        for utxo in existing {
            context.delete(utxo)
        }

        // Insert new ones
        for utxo in utxos {
            let cached = CachedUTXO(from: utxo)
            context.insert(cached)
        }
        try? context.save()
    }

    func fetchUTXOs(forWallet walletId: UUID) -> [CachedUTXO] {
        let descriptor = FetchDescriptor<CachedUTXO>(
            predicate: #Predicate { $0.walletId == walletId },
            sortBy: [SortDescriptor(\.amount, order: .reverse)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    // MARK: - Clear Cache

    func clearAll() {
        try? context.delete(model: CachedWallet.self)
        try? context.delete(model: CachedTransaction.self)
        try? context.delete(model: CachedAddress.self)
        try? context.delete(model: CachedUTXO.self)
        try? context.save()
    }

    func clearWalletData(walletId: UUID) {
        let transactions = fetchTransactions(forWallet: walletId, limit: Int.max)
        for tx in transactions {
            context.delete(tx)
        }

        let addresses = fetchAddresses(forWallet: walletId)
        for addr in addresses {
            context.delete(addr)
        }

        let utxos = fetchUTXOs(forWallet: walletId)
        for utxo in utxos {
            context.delete(utxo)
        }

        if let wallet = wallet(id: walletId) {
            context.delete(wallet)
        }

        try? context.save()
    }
}
