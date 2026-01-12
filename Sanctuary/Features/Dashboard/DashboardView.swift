import SwiftUI

/// Main dashboard screen showing wallets and recent activity
struct DashboardView: View {
    @State private var viewModel = DashboardViewModel()
    @State private var selectedWallet: Wallet?
    @State private var showingReceive = false
    @State private var showingSend = false

    var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 24) {
                    // Total Balance Header
                    totalBalanceSection

                    // Quick Actions
                    quickActionsSection

                    // Wallets List
                    walletsSection

                    // Recent Transactions
                    if !viewModel.recentTransactions.isEmpty {
                        recentTransactionsSection
                    }
                }
                .padding()
            }
            .navigationTitle("Sanctuary")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await viewModel.refresh() }
                    } label: {
                        if viewModel.isRefreshing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(viewModel.isRefreshing)
                }
            }
            .refreshable {
                await viewModel.refresh()
            }
            .task {
                await viewModel.load()
            }
            .navigationDestination(item: $selectedWallet) { wallet in
                WalletDetailView(wallet: wallet)
            }
            .sheet(isPresented: $showingReceive) {
                if let wallet = viewModel.wallets.first {
                    NavigationStack {
                        ReceiveView(wallet: wallet)
                    }
                }
            }
        }
    }

    // MARK: - Sections

    private var totalBalanceSection: some View {
        VStack(spacing: 8) {
            Text("Total Balance")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            BalanceView(
                satoshis: viewModel.totalBalance,
                isLoading: viewModel.isLoading
            )

            if viewModel.unconfirmedBalance != 0 {
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption)
                    Text("\(viewModel.unconfirmedBalance > 0 ? "+" : "")\(BitcoinUnit.sats.format(satoshis: viewModel.unconfirmedBalance)) sats pending")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var quickActionsSection: some View {
        HStack(spacing: 16) {
            QuickActionButton(
                title: "Send",
                icon: "arrow.up.circle.fill",
                color: .blue
            ) {
                showingSend = true
            }
            .disabled(viewModel.wallets.isEmpty)

            QuickActionButton(
                title: "Receive",
                icon: "arrow.down.circle.fill",
                color: .green
            ) {
                showingReceive = true
            }
            .disabled(viewModel.wallets.isEmpty)

            QuickActionButton(
                title: "Scan",
                icon: "qrcode.viewfinder",
                color: .orange
            ) {
                // TODO: Implement QR scanner
            }
        }
    }

    private var walletsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Wallets")
                    .font(.headline)

                Spacer()

                if viewModel.wallets.count > 3 {
                    NavigationLink {
                        WalletListView(wallets: viewModel.wallets)
                    } label: {
                        Text("See All")
                            .font(.subheadline)
                    }
                }
            }

            if viewModel.isLoading && viewModel.wallets.isEmpty {
                ForEach(0..<3, id: \.self) { _ in
                    WalletRowPlaceholder()
                }
            } else if viewModel.wallets.isEmpty {
                EmptyWalletsView()
            } else {
                ForEach(viewModel.wallets.prefix(3)) { wallet in
                    WalletRowView(wallet: wallet) {
                        selectedWallet = wallet
                    }
                }
            }
        }
    }

    private var recentTransactionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Activity")
                .font(.headline)

            ForEach(viewModel.recentTransactions.prefix(5)) { transaction in
                TransactionRowView(transaction: transaction)
            }
        }
    }
}

// MARK: - Quick Action Button

struct QuickActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 28))
                    .foregroundStyle(color)

                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Empty State

struct EmptyWalletsView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "wallet.pass")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)

            Text("No Wallets")
                .font(.headline)

            Text("Your wallets will appear here once synced from Sanctuary.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    DashboardView()
}
