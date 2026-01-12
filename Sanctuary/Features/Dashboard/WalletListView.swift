import SwiftUI

/// Full list of wallets (when "See All" is tapped)
struct WalletListView: View {
    let wallets: [Wallet]
    @State private var selectedWallet: Wallet?
    @State private var searchText = ""

    var filteredWallets: [Wallet] {
        if searchText.isEmpty {
            return wallets
        }
        return wallets.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        List {
            ForEach(filteredWallets) { wallet in
                WalletRowView(wallet: wallet) {
                    selectedWallet = wallet
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .searchable(text: $searchText, prompt: "Search wallets")
        .navigationTitle("Wallets")
        .navigationDestination(item: $selectedWallet) { wallet in
            WalletDetailView(wallet: wallet)
        }
    }
}

/// Grouped wallet list by network
struct GroupedWalletListView: View {
    let wallets: [Wallet]
    @State private var selectedWallet: Wallet?

    private var groupedWallets: [Network: [Wallet]] {
        Dictionary(grouping: wallets, by: { $0.network })
    }

    private var sortedNetworks: [Network] {
        [.mainnet, .testnet, .signet, .regtest].filter { groupedWallets[$0] != nil }
    }

    var body: some View {
        List {
            ForEach(sortedNetworks, id: \.self) { network in
                Section {
                    ForEach(groupedWallets[network] ?? []) { wallet in
                        WalletRowView(wallet: wallet) {
                            selectedWallet = wallet
                        }
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                } header: {
                    Text(network.displayName)
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("Wallets")
        .navigationDestination(item: $selectedWallet) { wallet in
            WalletDetailView(wallet: wallet)
        }
    }
}

#Preview {
    NavigationStack {
        WalletListView(wallets: [
            Wallet(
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
            ),
            Wallet(
                id: UUID(),
                name: "Test Wallet",
                description: nil,
                network: .testnet,
                scriptType: .p2tr,
                walletType: .singlesig,
                balance: WalletBalance(confirmed: 5000000, unconfirmed: 0),
                addressCount: 5,
                transactionCount: 10,
                lastSync: Date(),
                createdAt: Date(),
                updatedAt: Date()
            )
        ])
    }
}
