import Foundation
import OSLog

/// Service for wallet-related API operations
actor WalletService {
    static let shared = WalletService()

    private let logger = Logger(subsystem: "com.sanctuary.wallet", category: "WalletService")

    private init() {}

    // MARK: - Wallets

    /// Fetch all wallets
    func fetchWallets() async throws -> [Wallet] {
        logger.debug("Fetching wallets")
        let response: WalletsResponse = try await APIClient.shared.request(.wallets)
        logger.info("Fetched \(response.wallets.count) wallets")

        // Cache wallets locally
        await MainActor.run {
            LocalCache.shared.saveWallets(response.wallets)
        }

        return response.wallets
    }

    /// Fetch a single wallet
    func fetchWallet(id: UUID) async throws -> Wallet {
        logger.debug("Fetching wallet: \(id)")
        let wallet: Wallet = try await APIClient.shared.request(.wallet(id: id))
        return wallet
    }

    /// Fetch wallet statistics
    func fetchWalletStats(id: UUID) async throws -> WalletStats {
        logger.debug("Fetching wallet stats: \(id)")
        let stats: WalletStats = try await APIClient.shared.request(.walletStats(id: id))
        return stats
    }

    /// Sync a wallet with the blockchain
    func syncWallet(id: UUID) async throws -> SyncWalletResponse {
        logger.debug("Syncing wallet: \(id)")
        let response: SyncWalletResponse = try await APIClient.shared.request(.syncWallet(id: id))
        logger.info("Sync complete: \(response.newTransactions) new transactions")
        return response
    }

    // MARK: - Transactions

    /// Fetch transactions for a wallet
    func fetchTransactions(walletId: UUID, page: Int = 1, pageSize: Int = 50) async throws -> TransactionsResponse {
        logger.debug("Fetching transactions for wallet: \(walletId)")
        let queryItems = [
            URLQueryItem(name: "page", value: "\(page)"),
            URLQueryItem(name: "page_size", value: "\(pageSize)")
        ]
        let response: TransactionsResponse = try await APIClient.shared.request(
            .transactions(walletId: walletId),
            queryItems: queryItems
        )
        logger.info("Fetched \(response.transactions.count) transactions")

        // Cache transactions locally
        await MainActor.run {
            LocalCache.shared.saveTransactions(response.transactions, forWallet: walletId)
        }

        return response
    }

    /// Fetch a single transaction
    func fetchTransaction(walletId: UUID, txId: UUID) async throws -> Transaction {
        logger.debug("Fetching transaction: \(txId)")
        let transaction: Transaction = try await APIClient.shared.request(
            .transaction(walletId: walletId, txId: txId)
        )
        return transaction
    }

    // MARK: - Addresses

    /// Fetch addresses for a wallet
    func fetchAddresses(walletId: UUID, type: AddressType? = nil) async throws -> AddressesResponse {
        logger.debug("Fetching addresses for wallet: \(walletId)")
        var queryItems: [URLQueryItem]?
        if let type {
            queryItems = [URLQueryItem(name: "type", value: type.rawValue)]
        }
        let response: AddressesResponse = try await APIClient.shared.request(
            .addresses(walletId: walletId),
            queryItems: queryItems
        )
        logger.info("Fetched \(response.addresses.count) addresses")

        // Cache addresses locally
        await MainActor.run {
            LocalCache.shared.saveAddresses(response.addresses, forWallet: walletId)
        }

        return response
    }

    /// Generate a new address
    func generateAddress(walletId: UUID, type: AddressType = .receive, label: String? = nil) async throws -> Address {
        logger.debug("Generating new address for wallet: \(walletId)")
        let request = GenerateAddressRequest(type: type, label: label)
        let response: GenerateAddressResponse = try await APIClient.shared.request(
            .generateAddress(walletId: walletId),
            body: request
        )
        logger.info("Generated new address: \(response.address.shortAddress)")
        return response.address
    }

    // MARK: - UTXOs

    /// Fetch UTXOs for a wallet
    func fetchUTXOs(walletId: UUID) async throws -> UTXOsResponse {
        logger.debug("Fetching UTXOs for wallet: \(walletId)")
        let response: UTXOsResponse = try await APIClient.shared.request(.utxos(walletId: walletId))
        logger.info("Fetched \(response.utxos.count) UTXOs")

        // Cache UTXOs locally
        await MainActor.run {
            LocalCache.shared.saveUTXOs(response.utxos, forWallet: walletId)
        }

        return response
    }

    // MARK: - Labels

    /// Fetch labels for a wallet
    func fetchLabels(walletId: UUID) async throws -> [WalletLabel] {
        logger.debug("Fetching labels for wallet: \(walletId)")
        let response: LabelsResponse = try await APIClient.shared.request(.labels(walletId: walletId))
        return response.labels
    }

    /// Create a new label
    func createLabel(walletId: UUID, label: CreateLabelRequest) async throws -> WalletLabel {
        logger.debug("Creating label for wallet: \(walletId)")
        let response: WalletLabel = try await APIClient.shared.request(
            .createLabel(walletId: walletId),
            body: label
        )
        return response
    }

    /// Update a label
    func updateLabel(id: UUID, label: UpdateLabelRequest) async throws -> WalletLabel {
        logger.debug("Updating label: \(id)")
        let response: WalletLabel = try await APIClient.shared.request(
            .updateLabel(id: id),
            body: label
        )
        return response
    }

    /// Delete a label
    func deleteLabel(id: UUID) async throws {
        logger.debug("Deleting label: \(id)")
        try await APIClient.shared.request(.deleteLabel(id: id))
    }
}
