import SwiftUI

/// A row displaying an address
struct AddressRowView: View {
    let address: Address
    @State private var showCopied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                // Address type badge
                Text(address.addressType.displayName)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(badgeColor.opacity(0.15))
                    .foregroundStyle(badgeColor)
                    .clipShape(Capsule())

                if address.isUsed {
                    Text("Used")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if address.balance > 0 {
                    CompactBalanceView(satoshis: address.balance)
                }
            }

            // Address
            HStack {
                Text(address.address)
                    .font(.system(.caption, design: .monospaced))
                    .lineLimit(1)
                    .truncationMode(.middle)

                Spacer()

                Button {
                    copyAddress()
                } label: {
                    Image(systemName: showCopied ? "checkmark" : "doc.on.doc")
                        .font(.caption)
                        .foregroundStyle(showCopied ? .green : .secondary)
                }
            }

            // Label if present
            if let label = address.label {
                HStack(spacing: 4) {
                    Image(systemName: "tag")
                        .font(.caption2)
                    Text(label)
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
            }

            // Stats
            HStack(spacing: 16) {
                if let path = address.derivationPath {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.branch")
                            .font(.caption2)
                        Text(path)
                            .font(.caption2)
                    }
                    .foregroundStyle(.secondary)
                }

                if address.transactionCount > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.caption2)
                        Text("\(address.transactionCount) txs")
                            .font(.caption2)
                    }
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var badgeColor: Color {
        address.addressType == .receive ? .green : .orange
    }

    private func copyAddress() {
        UIPasteboard.general.string = address.address
        showCopied = true

        // Reset after 2 seconds
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            showCopied = false
        }
    }
}

/// List of addresses with filtering
struct AddressListView: View {
    let walletId: UUID
    @State private var addresses: [Address] = []
    @State private var isLoading = false
    @State private var selectedFilter: AddressType?

    var filteredAddresses: [Address] {
        guard let filter = selectedFilter else { return addresses }
        return addresses.filter { $0.addressType == filter }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Filter
            Picker("Type", selection: $selectedFilter) {
                Text("All").tag(AddressType?.none)
                Text("Receive").tag(AddressType?.some(.receive))
                Text("Change").tag(AddressType?.some(.change))
            }
            .pickerStyle(.segmented)
            .padding()

            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filteredAddresses.isEmpty {
                EmptyStateView(
                    icon: "at",
                    title: "No Addresses",
                    message: "No addresses match your filter."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(filteredAddresses) { address in
                        AddressRowView(address: address)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("Addresses")
        .task {
            await loadAddresses()
        }
    }

    private func loadAddresses() async {
        isLoading = true
        do {
            let response = try await WalletService.shared.fetchAddresses(walletId: walletId)
            addresses = response.addresses
        } catch {
            // Handle error
        }
        isLoading = false
    }
}

#Preview {
    AddressRowView(
        address: Address(
            id: UUID(),
            walletId: UUID(),
            address: "bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh",
            addressType: .receive,
            derivationPath: "m/84'/0'/0'/0/0",
            index: 0,
            isUsed: true,
            balance: 50000,
            transactionCount: 3,
            label: "Alice's payment",
            createdAt: Date()
        )
    )
    .padding()
}
