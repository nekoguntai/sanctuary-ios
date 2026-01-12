import Foundation
import OSLog

/// View model for the Dashboard screen
@MainActor
@Observable
final class DashboardViewModel {
    // MARK: - State

    var wallets: [Wallet] = []
    var recentTransactions: [Transaction] = []
    var isLoading = false
    var isRefreshing = false
    var errorMessage: String?

    // MARK: - Computed Properties

    /// Total balance across all wallets (in satoshis)
    var totalBalance: Int64 {
        wallets.reduce(0) { $0 + $1.totalBalance }
    }

    /// Total confirmed balance
    var confirmedBalance: Int64 {
        wallets.reduce(0) { $0 + $1.confirmedBalance }
    }

    /// Total unconfirmed balance
    var unconfirmedBalance: Int64 {
        wallets.reduce(0) { $0 + $1.unconfirmedBalance }
    }

    /// Whether there are any wallets
    var hasWallets: Bool {
        !wallets.isEmpty
    }

    // MARK: - Private

    private let logger = Logger(subsystem: "com.sanctuary.wallet", category: "DashboardViewModel")

    // MARK: - Actions

    /// Load dashboard data
    func load() async {
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil

        do {
            // Fetch wallets
            wallets = try await WalletService.shared.fetchWallets()

            // Fetch recent transactions from the first few wallets
            await loadRecentTransactions()

            logger.info("Dashboard loaded: \(self.wallets.count) wallets")
        } catch {
            logger.error("Failed to load dashboard: \(error.localizedDescription)")
            errorMessage = error.localizedDescription

            // Try to load from cache
            loadFromCache()
        }

        isLoading = false
    }

    /// Refresh dashboard data (pull-to-refresh)
    func refresh() async {
        guard !isRefreshing else { return }

        isRefreshing = true
        errorMessage = nil

        do {
            wallets = try await WalletService.shared.fetchWallets()
            await loadRecentTransactions()
        } catch {
            logger.error("Failed to refresh dashboard: \(error.localizedDescription)")
            errorMessage = error.localizedDescription
        }

        isRefreshing = false
    }

    /// Sync a specific wallet
    func syncWallet(_ wallet: Wallet) async {
        do {
            let result = try await WalletService.shared.syncWallet(id: wallet.id)
            logger.info("Synced wallet \(wallet.name): \(result.newTransactions) new transactions")

            // Reload dashboard to get updated data
            await refresh()
        } catch {
            logger.error("Failed to sync wallet: \(error.localizedDescription)")
            errorMessage = "Failed to sync: \(error.localizedDescription)"
        }
    }

    // MARK: - Private Methods

    private func loadRecentTransactions() async {
        var transactions: [Transaction] = []

        // Get recent transactions from each wallet
        for wallet in wallets.prefix(5) {
            do {
                let response = try await WalletService.shared.fetchTransactions(
                    walletId: wallet.id,
                    page: 1,
                    pageSize: 10
                )
                transactions.append(contentsOf: response.transactions)
            } catch {
                logger.warning("Failed to fetch transactions for wallet \(wallet.id): \(error.localizedDescription)")
            }
        }

        // Sort by date and take most recent
        recentTransactions = transactions
            .sorted { ($0.timestamp ?? $0.receivedAt) > ($1.timestamp ?? $1.receivedAt) }
            .prefix(10)
            .map { $0 }
    }

    private func loadFromCache() {
        let cachedWallets = LocalCache.shared.fetchWallets()
        if !cachedWallets.isEmpty {
            wallets = cachedWallets.map { $0.toWallet() }
            logger.info("Loaded \(cachedWallets.count) wallets from cache")
        }
    }
}
