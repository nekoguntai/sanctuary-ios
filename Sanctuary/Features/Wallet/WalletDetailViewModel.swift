import Foundation
import OSLog

/// View model for the Wallet Detail screen
@MainActor
@Observable
final class WalletDetailViewModel {
    // MARK: - State

    let wallet: Wallet
    var transactions: [Transaction] = []
    var addresses: [Address] = []
    var utxos: [UTXO] = []
    var stats: WalletStats?

    var isLoading = false
    var isRefreshing = false
    var isSyncing = false
    var errorMessage: String?

    // Pagination
    var currentPage = 1
    var hasMoreTransactions = true
    private let pageSize = 20

    // MARK: - Private

    private let logger = Logger(subsystem: "com.sanctuary.wallet", category: "WalletDetailViewModel")

    // MARK: - Initialization

    init(wallet: Wallet) {
        self.wallet = wallet
    }

    // MARK: - Actions

    /// Load initial wallet data
    func load() async {
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil

        do {
            // Load transactions first page
            let txResponse = try await WalletService.shared.fetchTransactions(
                walletId: wallet.id,
                page: 1,
                pageSize: pageSize
            )
            transactions = txResponse.transactions
            hasMoreTransactions = txResponse.transactions.count == pageSize

            logger.info("Loaded \(self.transactions.count) transactions for wallet \(self.wallet.name)")
        } catch {
            logger.error("Failed to load wallet data: \(error.localizedDescription)")
            errorMessage = error.localizedDescription
            loadFromCache()
        }

        isLoading = false
    }

    /// Refresh wallet data (pull-to-refresh)
    func refresh() async {
        guard !isRefreshing else { return }

        isRefreshing = true
        errorMessage = nil
        currentPage = 1

        do {
            let txResponse = try await WalletService.shared.fetchTransactions(
                walletId: wallet.id,
                page: 1,
                pageSize: pageSize
            )
            transactions = txResponse.transactions
            hasMoreTransactions = txResponse.transactions.count == pageSize
        } catch {
            logger.error("Failed to refresh wallet: \(error.localizedDescription)")
            errorMessage = error.localizedDescription
        }

        isRefreshing = false
    }

    /// Load more transactions (pagination)
    func loadMoreTransactions() async {
        guard hasMoreTransactions && !isLoading else { return }

        let nextPage = currentPage + 1

        do {
            let txResponse = try await WalletService.shared.fetchTransactions(
                walletId: wallet.id,
                page: nextPage,
                pageSize: pageSize
            )
            transactions.append(contentsOf: txResponse.transactions)
            currentPage = nextPage
            hasMoreTransactions = txResponse.transactions.count == pageSize
        } catch {
            logger.error("Failed to load more transactions: \(error.localizedDescription)")
        }
    }

    /// Sync wallet with blockchain
    func sync() async {
        guard !isSyncing else { return }

        isSyncing = true
        errorMessage = nil

        do {
            let result = try await WalletService.shared.syncWallet(id: wallet.id)
            logger.info("Sync complete: \(result.newTransactions) new transactions")

            // Refresh data after sync
            await refresh()
        } catch {
            logger.error("Sync failed: \(error.localizedDescription)")
            errorMessage = "Sync failed: \(error.localizedDescription)"
        }

        isSyncing = false
    }

    /// Load addresses
    func loadAddresses() async {
        do {
            let response = try await WalletService.shared.fetchAddresses(walletId: wallet.id)
            addresses = response.addresses
            logger.info("Loaded \(self.addresses.count) addresses")
        } catch {
            logger.error("Failed to load addresses: \(error.localizedDescription)")
        }
    }

    /// Load UTXOs
    func loadUTXOs() async {
        do {
            let response = try await WalletService.shared.fetchUTXOs(walletId: wallet.id)
            utxos = response.utxos
            logger.info("Loaded \(self.utxos.count) UTXOs")
        } catch {
            logger.error("Failed to load UTXOs: \(error.localizedDescription)")
        }
    }

    /// Load wallet statistics
    func loadStats() async {
        do {
            stats = try await WalletService.shared.fetchWalletStats(id: wallet.id)
        } catch {
            logger.error("Failed to load wallet stats: \(error.localizedDescription)")
        }
    }

    // MARK: - Private Methods

    private func loadFromCache() {
        let cachedTx = LocalCache.shared.fetchTransactions(forWallet: wallet.id)
        if !cachedTx.isEmpty {
            transactions = cachedTx.map { $0.toTransaction() }
            logger.info("Loaded \(cachedTx.count) transactions from cache")
        }
    }
}
