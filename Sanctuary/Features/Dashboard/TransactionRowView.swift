import SwiftUI

/// A row displaying a transaction summary
struct TransactionRowView: View {
    let transaction: Transaction

    var body: some View {
        HStack(spacing: 12) {
            // Transaction Icon
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 40, height: 40)

                Image(systemName: transaction.type.iconName)
                    .font(.system(size: 16))
                    .foregroundStyle(iconColor)
            }

            // Transaction Info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(transaction.type.displayName)
                        .font(.subheadline)
                        .fontWeight(.medium)

                    if transaction.status == .pending {
                        Image(systemName: "clock")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }

                Text(formattedDate)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Amount
            VStack(alignment: .trailing, spacing: 4) {
                BitcoinAmountView(
                    satoshis: transaction.displayAmount,
                    unit: .sats,
                    showSign: true,
                    font: .subheadline.weight(.medium)
                )

                if transaction.confirmations > 0 {
                    Text("\(min(transaction.confirmations, 6))/6 conf")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Unconfirmed")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
        }
        .padding(.vertical, 8)
    }

    private var iconColor: Color {
        switch transaction.type {
        case .received:
            return .green
        case .sent:
            return .red
        case .selfTransfer:
            return .blue
        }
    }

    private var formattedDate: String {
        let date = transaction.timestamp ?? transaction.receivedAt
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

/// Detailed transaction row for transaction history
struct TransactionDetailRowView: View {
    let transaction: Transaction
    var showWalletName: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                // Transaction Icon
                ZStack {
                    Circle()
                        .fill(iconColor.opacity(0.15))
                        .frame(width: 44, height: 44)

                    Image(systemName: transaction.type.iconName)
                        .font(.system(size: 18))
                        .foregroundStyle(iconColor)
                }

                // Transaction Info
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(transaction.type.displayName)
                            .font(.headline)

                        Spacer()

                        BitcoinAmountView(
                            satoshis: transaction.displayAmount,
                            unit: .sats,
                            showSign: true,
                            font: .headline
                        )
                    }

                    HStack {
                        Text(formattedDate)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Spacer()

                        statusBadge
                    }
                }
            }

            // Transaction ID
            HStack {
                Text("txid:")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(transaction.txid)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            // Fee if sent
            if let fee = transaction.fee, transaction.type == .sent {
                HStack {
                    Text("Fee:")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text("\(fee) sats")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            // Labels
            if let labels = transaction.labels, !labels.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(labels, id: \.self) { label in
                            Text(label)
                                .font(.caption2)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.blue.opacity(0.1))
                                .foregroundStyle(.blue)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var iconColor: Color {
        switch transaction.type {
        case .received:
            return .green
        case .sent:
            return .red
        case .selfTransfer:
            return .blue
        }
    }

    private var formattedDate: String {
        let date = transaction.timestamp ?? transaction.receivedAt
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private var statusBadge: some View {
        Group {
            if transaction.confirmations == 0 {
                Label("Pending", systemImage: "clock")
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.orange.opacity(0.2))
                    .foregroundStyle(.orange)
                    .clipShape(Capsule())
            } else if transaction.confirmations < 6 {
                Label("\(transaction.confirmations)/6", systemImage: "checkmark")
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.blue.opacity(0.2))
                    .foregroundStyle(.blue)
                    .clipShape(Capsule())
            } else {
                Label("Confirmed", systemImage: "checkmark.circle.fill")
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.green.opacity(0.2))
                    .foregroundStyle(.green)
                    .clipShape(Capsule())
            }
        }
    }
}

#Preview {
    VStack {
        TransactionRowView(
            transaction: Transaction(
                id: UUID(),
                txid: "abc123def456789...",
                walletId: UUID(),
                type: .received,
                status: .confirmed,
                amount: 50000,
                fee: nil,
                confirmations: 6,
                blockHeight: 800000,
                blockHash: nil,
                timestamp: Date().addingTimeInterval(-3600),
                receivedAt: Date().addingTimeInterval(-3600),
                inputs: nil,
                outputs: nil,
                memo: nil,
                labels: nil
            )
        )

        TransactionRowView(
            transaction: Transaction(
                id: UUID(),
                txid: "def789abc123456...",
                walletId: UUID(),
                type: .sent,
                status: .pending,
                amount: 25000,
                fee: 250,
                confirmations: 0,
                blockHeight: nil,
                blockHash: nil,
                timestamp: nil,
                receivedAt: Date().addingTimeInterval(-300),
                inputs: nil,
                outputs: nil,
                memo: nil,
                labels: ["Payment", "Alice"]
            )
        )
    }
    .padding()
}
