import SwiftUI

/// A row displaying a UTXO
struct UTXORowView: View {
    let utxo: UTXO
    @State private var showCopied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header with amount and status
            HStack {
                CompactBalanceView(satoshis: utxo.amount)

                Spacer()

                HStack(spacing: 6) {
                    if utxo.isLocked {
                        StatusBadge(text: "Locked", color: .red, icon: "lock.fill")
                    }

                    if !utxo.isConfirmed {
                        StatusBadge(text: "Pending", color: .orange, icon: "clock")
                    } else if utxo.isSpendable {
                        StatusBadge(text: "Spendable", color: .green, icon: "checkmark")
                    }
                }
            }

            // Outpoint
            HStack {
                Text(utxo.outpoint)
                    .font(.system(.caption, design: .monospaced))
                    .lineLimit(1)
                    .truncationMode(.middle)

                Spacer()

                Button {
                    copyOutpoint()
                } label: {
                    Image(systemName: showCopied ? "checkmark" : "doc.on.doc")
                        .font(.caption)
                        .foregroundStyle(showCopied ? .green : .secondary)
                }
            }

            // Address
            HStack(spacing: 4) {
                Image(systemName: "at")
                    .font(.caption2)
                Text(utxo.address)
                    .font(.caption)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .foregroundStyle(.secondary)

            // Additional info
            HStack(spacing: 16) {
                if utxo.confirmations > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "cube.fill")
                            .font(.caption2)
                        Text("\(utxo.confirmations) conf")
                            .font(.caption2)
                    }
                    .foregroundStyle(.secondary)
                }

                if let path = utxo.derivationPath {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.branch")
                            .font(.caption2)
                        Text(path)
                            .font(.caption2)
                    }
                    .foregroundStyle(.secondary)
                }
            }

            // Label if present
            if let label = utxo.label {
                HStack(spacing: 4) {
                    Image(systemName: "tag")
                        .font(.caption2)
                    Text(label)
                        .font(.caption)
                }
                .foregroundStyle(.blue)
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func copyOutpoint() {
        UIPasteboard.general.string = utxo.outpoint
        showCopied = true

        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            showCopied = false
        }
    }
}

struct StatusBadge: View {
    let text: String
    let color: Color
    let icon: String?

    init(text: String, color: Color, icon: String? = nil) {
        self.text = text
        self.color = color
        self.icon = icon
    }

    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.caption2)
            }
            Text(text)
                .font(.caption2)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(color.opacity(0.15))
        .foregroundStyle(color)
        .clipShape(Capsule())
    }
}

/// List of UTXOs with filtering and selection
struct UTXOListView: View {
    let walletId: UUID
    @State private var utxos: [UTXO] = []
    @State private var isLoading = false
    @State private var showOnlySpendable = false
    @State private var selection = UTXOSelection()

    var filteredUTXOs: [UTXO] {
        if showOnlySpendable {
            return utxos.filter { $0.isSpendable }
        }
        return utxos
    }

    var body: some View {
        VStack(spacing: 0) {
            // Filter and stats
            VStack(spacing: 8) {
                HStack {
                    Toggle("Spendable Only", isOn: $showOnlySpendable)
                        .font(.subheadline)
                }

                HStack {
                    Text("\(filteredUTXOs.count) UTXOs")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Text("Total: \(BitcoinUnit.sats.format(satoshis: filteredUTXOs.reduce(0) { $0 + $1.amount })) sats")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
            .background(.ultraThinMaterial)

            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filteredUTXOs.isEmpty {
                EmptyStateView(
                    icon: "bitcoinsign.circle",
                    title: "No UTXOs",
                    message: showOnlySpendable ? "No spendable UTXOs available." : "Your UTXOs will appear here."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(filteredUTXOs, id: \.id) { utxo in
                        UTXORowView(utxo: utxo)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("UTXOs")
        .task {
            await loadUTXOs()
        }
    }

    private func loadUTXOs() async {
        isLoading = true
        do {
            let response = try await WalletService.shared.fetchUTXOs(walletId: walletId)
            utxos = response.utxos
        } catch {
            // Handle error
        }
        isLoading = false
    }
}

#Preview {
    UTXORowView(
        utxo: UTXO(
            id: "abc123:0",
            walletId: UUID(),
            txid: "abc123def456789abc123def456789abc123def456789abc123def456789abcd",
            vout: 0,
            address: "bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh",
            amount: 50000,
            confirmations: 6,
            blockHeight: 800000,
            scriptPubKey: nil,
            isSpent: false,
            isLocked: false,
            label: "Alice's payment",
            derivationPath: "m/84'/0'/0'/0/0"
        )
    )
    .padding()
}
