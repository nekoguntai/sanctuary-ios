import SwiftUI

/// Detailed view of a single wallet
struct WalletDetailView: View {
    let wallet: Wallet
    @State private var viewModel: WalletDetailViewModel
    @State private var selectedTab = 0
    @State private var showingReceive = false
    @State private var showingSend = false

    init(wallet: Wallet) {
        self.wallet = wallet
        self._viewModel = State(initialValue: WalletDetailViewModel(wallet: wallet))
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(spacing: 20) {
                // Balance Header
                balanceHeader

                // Quick Actions
                quickActions

                // Tab Selector
                tabSelector

                // Content based on selected tab
                switch selectedTab {
                case 0:
                    transactionsContent
                case 1:
                    addressesContent
                case 2:
                    utxosContent
                default:
                    EmptyView()
                }
            }
            .padding()
        }
        .navigationTitle(wallet.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        Task { await viewModel.sync() }
                    } label: {
                        Label("Sync Wallet", systemImage: "arrow.triangle.2.circlepath")
                    }
                    .disabled(viewModel.isSyncing)

                    Button {
                        Task { await viewModel.loadStats() }
                    } label: {
                        Label("View Stats", systemImage: "chart.bar")
                    }
                } label: {
                    if viewModel.isSyncing {
                        ProgressView()
                    } else {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .refreshable {
            await viewModel.refresh()
        }
        .task {
            await viewModel.load()
        }
        .sheet(isPresented: $showingReceive) {
            NavigationStack {
                ReceiveView(wallet: wallet)
            }
        }
    }

    // MARK: - Balance Header

    private var balanceHeader: some View {
        VStack(spacing: 8) {
            BalanceView(
                satoshis: wallet.totalBalance,
                isLoading: viewModel.isLoading
            )

            if wallet.unconfirmedBalance != 0 {
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption)
                    Text("\(wallet.unconfirmedBalance > 0 ? "+" : "")\(BitcoinUnit.sats.format(satoshis: wallet.unconfirmedBalance)) sats pending")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
            }

            // Wallet info badges
            HStack(spacing: 8) {
                InfoBadge(text: wallet.walletType.displayName, color: .blue)
                InfoBadge(text: wallet.scriptType.displayName, color: .purple)
                if wallet.network.isTestNetwork {
                    InfoBadge(text: wallet.network.displayName, color: .orange)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Quick Actions

    private var quickActions: some View {
        HStack(spacing: 12) {
            Button {
                showingSend = true
            } label: {
                Label("Send", systemImage: "arrow.up.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            Button {
                showingReceive = true
            } label: {
                Label("Receive", systemImage: "arrow.down.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.green)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    // MARK: - Tab Selector

    private var tabSelector: some View {
        HStack(spacing: 0) {
            TabButton(title: "Transactions", isSelected: selectedTab == 0) {
                selectedTab = 0
            }
            TabButton(title: "Addresses", isSelected: selectedTab == 1) {
                selectedTab = 1
                Task { await viewModel.loadAddresses() }
            }
            TabButton(title: "UTXOs", isSelected: selectedTab == 2) {
                selectedTab = 2
                Task { await viewModel.loadUTXOs() }
            }
        }
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Transactions Content

    private var transactionsContent: some View {
        LazyVStack(spacing: 12) {
            if viewModel.isLoading && viewModel.transactions.isEmpty {
                ForEach(0..<5, id: \.self) { _ in
                    TransactionRowPlaceholder()
                }
            } else if viewModel.transactions.isEmpty {
                EmptyStateView(
                    icon: "arrow.left.arrow.right",
                    title: "No Transactions",
                    message: "Transactions will appear here once you send or receive Bitcoin."
                )
            } else {
                ForEach(viewModel.transactions) { transaction in
                    TransactionDetailRowView(transaction: transaction)
                }

                if viewModel.hasMoreTransactions {
                    Button {
                        Task { await viewModel.loadMoreTransactions() }
                    } label: {
                        Text("Load More")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                }
            }
        }
    }

    // MARK: - Addresses Content

    private var addressesContent: some View {
        LazyVStack(spacing: 12) {
            if viewModel.addresses.isEmpty {
                EmptyStateView(
                    icon: "at",
                    title: "No Addresses",
                    message: "Generate a new address to receive Bitcoin."
                )
            } else {
                ForEach(viewModel.addresses) { address in
                    AddressRowView(address: address)
                }
            }
        }
    }

    // MARK: - UTXOs Content

    private var utxosContent: some View {
        LazyVStack(spacing: 12) {
            if viewModel.utxos.isEmpty {
                EmptyStateView(
                    icon: "bitcoinsign.circle",
                    title: "No UTXOs",
                    message: "Your unspent outputs will appear here."
                )
            } else {
                ForEach(viewModel.utxos, id: \.id) { utxo in
                    UTXORowView(utxo: utxo)
                }
            }
        }
    }
}

// MARK: - Supporting Views

struct TabButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundStyle(isSelected ? .primary : .secondary)
                .padding(.vertical, 10)
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity)
                .background(isSelected ? Color.accentColor.opacity(0.15) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

struct InfoBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.headline)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

struct TransactionRowPlaceholder: View {
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(.gray.opacity(0.2))
                .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 4) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(.gray.opacity(0.2))
                    .frame(width: 100, height: 16)

                RoundedRectangle(cornerRadius: 4)
                    .fill(.gray.opacity(0.2))
                    .frame(width: 80, height: 12)
            }

            Spacer()

            RoundedRectangle(cornerRadius: 4)
                .fill(.gray.opacity(0.2))
                .frame(width: 60, height: 16)
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        .redacted(reason: .placeholder)
    }
}

#Preview {
    NavigationStack {
        WalletDetailView(
            wallet: Wallet(
                id: UUID(),
                name: "Main Wallet",
                description: nil,
                network: .mainnet,
                scriptType: .p2wpkh,
                walletType: .singlesig,
                balance: WalletBalance(confirmed: 12345678, unconfirmed: 50000),
                addressCount: 25,
                transactionCount: 142,
                lastSync: Date(),
                createdAt: Date(),
                updatedAt: Date()
            )
        )
    }
}
