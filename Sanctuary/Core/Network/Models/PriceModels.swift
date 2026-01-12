import Foundation

/// Price response
struct PriceResponse: Codable {
    let prices: [String: PriceData] // currency code -> price data
    let timestamp: Date

    /// Get price for a specific currency
    func price(for currency: String) -> PriceData? {
        prices[currency.uppercased()]
    }

    /// USD price (most common)
    var usdPrice: PriceData? {
        price(for: "USD")
    }
}

/// Price data for a single currency
struct PriceData: Codable {
    let currency: String
    let price: Double
    let change24h: Double?
    let changePercent24h: Double?
    let high24h: Double?
    let low24h: Double?
    let marketCap: Double?
    let volume24h: Double?

    /// Formatted price string
    func formattedPrice(locale: Locale = .current) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        formatter.locale = locale
        return formatter.string(from: NSNumber(value: price)) ?? "\(currency) \(price)"
    }

    /// Formatted change percentage
    var formattedChangePercent: String? {
        guard let change = changePercent24h else { return nil }
        let formatter = NumberFormatter()
        formatter.numberStyle = .percent
        formatter.maximumFractionDigits = 2
        formatter.positivePrefix = "+"
        return formatter.string(from: NSNumber(value: change / 100))
    }

    /// Whether the price is up or down in the last 24h
    var isUp: Bool {
        (change24h ?? 0) >= 0
    }
}

/// Price history response
struct PriceHistoryResponse: Codable {
    let currency: String
    let interval: String
    let data: [PriceHistoryPoint]
}

/// Single price history point
struct PriceHistoryPoint: Codable, Identifiable {
    let timestamp: Date
    let price: Double

    var id: Date { timestamp }
}

/// Supported fiat currencies
enum FiatCurrency: String, CaseIterable {
    case usd = "USD"
    case eur = "EUR"
    case gbp = "GBP"
    case jpy = "JPY"
    case cad = "CAD"
    case aud = "AUD"
    case chf = "CHF"

    var displayName: String {
        switch self {
        case .usd:
            return "US Dollar"
        case .eur:
            return "Euro"
        case .gbp:
            return "British Pound"
        case .jpy:
            return "Japanese Yen"
        case .cad:
            return "Canadian Dollar"
        case .aud:
            return "Australian Dollar"
        case .chf:
            return "Swiss Franc"
        }
    }

    var symbol: String {
        switch self {
        case .usd:
            return "$"
        case .eur:
            return "€"
        case .gbp:
            return "£"
        case .jpy:
            return "¥"
        case .cad:
            return "C$"
        case .aud:
            return "A$"
        case .chf:
            return "Fr."
        }
    }
}
