import SwiftUI

/// A row displaying a wallet summary
struct WalletRowView: View {
    let wallet: Wallet
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Wallet Icon
                walletIcon

                // Wallet Info
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(wallet.name)
                            .font(.headline)
                            .lineLimit(1)

                        if wallet.network.isTestNetwork {
                            Text(wallet.network.displayName)
                                .font(.caption2)
                                .fontWeight(.medium)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.orange.opacity(0.2))
                                .foregroundStyle(.orange)
                                .clipShape(Capsule())
                        }
                    }

                    HStack(spacing: 8) {
                        Text(wallet.walletType.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text("•")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(wallet.scriptType.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                // Balance
                VStack(alignment: .trailing, spacing: 4) {
                    CompactBalanceView(satoshis: wallet.totalBalance)

                    if wallet.unconfirmedBalance != 0 {
                        HStack(spacing: 2) {
                            Image(systemName: "clock")
                                .font(.caption2)
                            Text("\(wallet.unconfirmedBalance > 0 ? "+" : "")\(wallet.unconfirmedBalance)")
                                .font(.caption2)
                        }
                        .foregroundStyle(.secondary)
                    }
                }

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private var walletIcon: some View {
        ZStack {
            Circle()
                .fill(walletColor.opacity(0.15))
                .frame(width: 44, height: 44)

            Image(systemName: walletIconName)
                .font(.system(size: 20))
                .foregroundStyle(walletColor)
        }
    }

    private var walletIconName: String {
        switch wallet.walletType {
        case .singlesig:
            return "key.fill"
        case .multisig:
            return "person.2.fill"
        case .watchOnly:
            return "eye.fill"
        }
    }

    private var walletColor: Color {
        switch wallet.network {
        case .mainnet:
            return .orange
        case .testnet:
            return .blue
        case .signet:
            return .purple
        case .regtest:
            return .gray
        }
    }
}

/// Placeholder for loading state
struct WalletRowPlaceholder: View {
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(.gray.opacity(0.2))
                .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 4) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(.gray.opacity(0.2))
                    .frame(width: 120, height: 16)

                RoundedRectangle(cornerRadius: 4)
                    .fill(.gray.opacity(0.2))
                    .frame(width: 80, height: 12)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(.gray.opacity(0.2))
                    .frame(width: 80, height: 16)
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        .redacted(reason: .placeholder)
    }
}

#Preview {
    VStack {
        WalletRowView(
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
        ) {}

        WalletRowView(
            wallet: Wallet(
                id: UUID(),
                name: "Multisig Vault",
                description: nil,
                network: .testnet,
                scriptType: .p2wsh,
                walletType: .multisig,
                balance: WalletBalance(confirmed: 5000000000, unconfirmed: 0),
                addressCount: 10,
                transactionCount: 5,
                lastSync: Date(),
                createdAt: Date(),
                updatedAt: Date()
            )
        ) {}

        WalletRowPlaceholder()
    }
    .padding()
}
