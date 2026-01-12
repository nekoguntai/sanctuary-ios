import SwiftUI

/// Display unit for Bitcoin amounts
enum BitcoinUnit: String, CaseIterable {
    case btc = "BTC"
    case sats = "sats"
    case mbtc = "mBTC"

    var displayName: String { rawValue }

    func format(satoshis: Int64) -> String {
        switch self {
        case .btc:
            let btc = Double(satoshis) / 100_000_000
            return formatBTC(btc)
        case .sats:
            return formatSats(satoshis)
        case .mbtc:
            let mbtc = Double(satoshis) / 100_000
            return formatMBTC(mbtc)
        }
    }

    private func formatBTC(_ btc: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 8
        formatter.groupingSeparator = ","
        formatter.decimalSeparator = "."
        return formatter.string(from: NSNumber(value: btc)) ?? "0"
    }

    private func formatSats(_ sats: Int64) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = ","
        return formatter.string(from: NSNumber(value: sats)) ?? "0"
    }

    private func formatMBTC(_ mbtc: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 5
        formatter.groupingSeparator = ","
        formatter.decimalSeparator = "."
        return formatter.string(from: NSNumber(value: mbtc)) ?? "0"
    }
}

/// A view that displays a Bitcoin amount in the selected unit
struct BitcoinAmountView: View {
    let satoshis: Int64
    var unit: BitcoinUnit = .btc
    var showUnit: Bool = true
    var showSign: Bool = false
    var font: Font = .body
    var unitFont: Font? = nil
    var color: Color? = nil

    var body: some View {
        HStack(spacing: 4) {
            if showSign && satoshis != 0 {
                Text(satoshis > 0 ? "+" : "")
                    .font(font)
                    .foregroundStyle(effectiveColor)
            }

            Text(unit.format(satoshis: abs(satoshis)))
                .font(font)
                .foregroundStyle(effectiveColor)
                .monospacedDigit()

            if showUnit {
                Text(unit.displayName)
                    .font(unitFont ?? font)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var effectiveColor: Color {
        if let color {
            return color
        }
        if showSign && satoshis != 0 {
            return satoshis > 0 ? .green : .red
        }
        return .primary
    }
}

/// Large balance display with BTC symbol
struct BalanceView: View {
    let satoshis: Int64
    var unit: BitcoinUnit = .btc
    var isLoading: Bool = false

    var body: some View {
        VStack(spacing: 4) {
            if isLoading {
                ProgressView()
                    .controlSize(.large)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Image(systemName: "bitcoinsign.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(.orange)

                    Text(unit.format(satoshis: satoshis))
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .monospacedDigit()

                    Text(unit.displayName)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

/// Compact balance for list rows
struct CompactBalanceView: View {
    let satoshis: Int64
    var unit: BitcoinUnit = .btc

    var body: some View {
        HStack(spacing: 2) {
            Text(unit.format(satoshis: satoshis))
                .fontWeight(.medium)
                .monospacedDigit()

            Text(unit.displayName)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview("Bitcoin Amounts") {
    VStack(spacing: 20) {
        BitcoinAmountView(satoshis: 123456789, unit: .btc)
        BitcoinAmountView(satoshis: 123456789, unit: .sats)
        BitcoinAmountView(satoshis: 123456789, unit: .mbtc)

        BitcoinAmountView(satoshis: 50000, showSign: true)
        BitcoinAmountView(satoshis: -50000, showSign: true)

        BalanceView(satoshis: 12345678900)
        BalanceView(satoshis: 0, isLoading: true)

        CompactBalanceView(satoshis: 250000)
    }
    .padding()
}
