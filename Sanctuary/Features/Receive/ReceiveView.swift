import SwiftUI

/// Receive Bitcoin screen with address generation and QR display
struct ReceiveView: View {
    let wallet: Wallet
    @Environment(\.dismiss) private var dismiss

    @State private var currentAddress: Address?
    @State private var isGenerating = false
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var showCopied = false
    @State private var requestAmount: String = ""
    @State private var label: String = ""
    @State private var showAmountInput = false

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(spacing: 24) {
                // QR Code
                qrCodeSection

                // Address
                if let address = currentAddress {
                    addressSection(address)
                }

                // Amount request (optional)
                if showAmountInput {
                    amountSection
                }

                // Generate new address button
                generateButton
            }
            .padding()
        }
        .navigationTitle("Receive")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") {
                    dismiss()
                }
            }
        }
        .task {
            await loadLatestAddress()
        }
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK") { errorMessage = nil }
        } message: {
            if let error = errorMessage {
                Text(error)
            }
        }
    }

    // MARK: - QR Code Section

    private var qrCodeSection: some View {
        VStack(spacing: 16) {
            if isLoading {
                ProgressView()
                    .frame(width: 220, height: 220)
            } else if let address = currentAddress {
                BitcoinQRView(
                    address: address.address,
                    amount: requestAmountSatoshis,
                    label: label.isEmpty ? nil : label,
                    size: 200
                )
            } else {
                RoundedRectangle(cornerRadius: 16)
                    .fill(.gray.opacity(0.2))
                    .frame(width: 220, height: 220)
                    .overlay {
                        VStack {
                            Image(systemName: "qrcode")
                                .font(.system(size: 40))
                            Text("No address")
                                .font(.caption)
                        }
                        .foregroundStyle(.secondary)
                    }
            }

            Text("Scan to send Bitcoin")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Address Section

    private func addressSection(_ address: Address) -> some View {
        VStack(spacing: 12) {
            // Address type badge
            HStack {
                Text(address.addressType.displayName)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.green.opacity(0.15))
                    .foregroundStyle(.green)
                    .clipShape(Capsule())

                if address.isUsed {
                    Text("Used")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.orange.opacity(0.15))
                        .foregroundStyle(.orange)
                        .clipShape(Capsule())
                }

                Spacer()
            }

            // Address text
            VStack(spacing: 8) {
                Text(address.address)
                    .font(.system(.body, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .textSelection(.enabled)

                // Copy button
                Button {
                    copyAddress(address.address)
                } label: {
                    HStack {
                        Image(systemName: showCopied ? "checkmark" : "doc.on.doc")
                        Text(showCopied ? "Copied!" : "Copy Address")
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(showCopied ? Color.green : Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))

            // Share button
            ShareLink(item: address.address) {
                Label("Share Address", systemImage: "square.and.arrow.up")
                    .font(.subheadline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    // MARK: - Amount Section

    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Request Amount (Optional)")
                .font(.headline)

            HStack {
                TextField("Amount in sats", text: $requestAmount)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)

                Text("sats")
                    .foregroundStyle(.secondary)
            }

            TextField("Label (Optional)", text: $label)
                .textFieldStyle(.roundedBorder)

            if let sats = requestAmountSatoshis, sats > 0 {
                HStack {
                    Text("=")
                        .foregroundStyle(.secondary)
                    BitcoinAmountView(satoshis: sats, unit: .btc)
                }
                .font(.subheadline)
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Generate Button

    private var generateButton: some View {
        VStack(spacing: 12) {
            Button {
                showAmountInput.toggle()
            } label: {
                Label(
                    showAmountInput ? "Hide Amount" : "Add Amount",
                    systemImage: showAmountInput ? "chevron.up" : "plus.circle"
                )
                .font(.subheadline)
            }

            Button {
                Task { await generateNewAddress() }
            } label: {
                HStack {
                    if isGenerating {
                        ProgressView()
                            .tint(.white)
                    }
                    Text(isGenerating ? "Generating..." : "Generate New Address")
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(.blue)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(isGenerating)
        }
    }

    // MARK: - Helpers

    private var requestAmountSatoshis: Int64? {
        guard let amount = Int64(requestAmount), amount > 0 else {
            return nil
        }
        return amount
    }

    private func loadLatestAddress() async {
        isLoading = true
        errorMessage = nil

        do {
            let response = try await WalletService.shared.fetchAddresses(
                walletId: wallet.id,
                type: .receive
            )

            // Find the latest unused address, or the most recent one
            let unusedAddress = response.addresses.first { !$0.isUsed }
            currentAddress = unusedAddress ?? response.addresses.first
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    private func generateNewAddress() async {
        isGenerating = true
        errorMessage = nil

        do {
            let address = try await WalletService.shared.generateAddress(
                walletId: wallet.id,
                type: .receive,
                label: label.isEmpty ? nil : label
            )
            currentAddress = address
        } catch {
            errorMessage = error.localizedDescription
        }

        isGenerating = false
    }

    private func copyAddress(_ address: String) {
        UIPasteboard.general.string = address
        showCopied = true

        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            showCopied = false
        }
    }
}

#Preview {
    NavigationStack {
        ReceiveView(
            wallet: Wallet(
                id: UUID(),
                name: "Main Wallet",
                description: nil,
                network: .mainnet,
                scriptType: .p2wpkh,
                walletType: .singlesig,
                balance: WalletBalance(confirmed: 12345678, unconfirmed: 0),
                addressCount: 25,
                transactionCount: 142,
                lastSync: Date(),
                createdAt: Date(),
                updatedAt: Date()
            )
        )
    }
}
