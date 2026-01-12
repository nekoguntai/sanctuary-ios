import Foundation

/// Bitcoin network status
struct BitcoinStatus: Codable {
    let network: Network
    let blockHeight: Int
    let blockHash: String
    let timestamp: Date
    let difficulty: Double
    let mempoolSize: Int
    let mempoolBytes: Int64
    let connected: Bool
    let synced: Bool
    let syncProgress: Double?

    /// Human-readable block height
    var formattedBlockHeight: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: blockHeight)) ?? "\(blockHeight)"
    }
}

/// Fee estimation targets
enum FeeTarget: Int, CaseIterable {
    case nextBlock = 1
    case thirtyMinutes = 3
    case oneHour = 6
    case threeHours = 18
    case sixHours = 36
    case oneDay = 144

    var displayName: String {
        switch self {
        case .nextBlock:
            return "Next Block (~10 min)"
        case .thirtyMinutes:
            return "~30 minutes"
        case .oneHour:
            return "~1 hour"
        case .threeHours:
            return "~3 hours"
        case .sixHours:
            return "~6 hours"
        case .oneDay:
            return "~1 day"
        }
    }

    var priority: FeePriority {
        switch self {
        case .nextBlock:
            return .high
        case .thirtyMinutes, .oneHour:
            return .medium
        default:
            return .low
        }
    }
}

/// Fee priority levels
enum FeePriority: String, CaseIterable {
    case high
    case medium
    case low

    var displayName: String {
        switch self {
        case .high:
            return "High Priority"
        case .medium:
            return "Medium Priority"
        case .low:
            return "Low Priority"
        }
    }

    var iconName: String {
        switch self {
        case .high:
            return "bolt.fill"
        case .medium:
            return "clock.fill"
        case .low:
            return "leaf.fill"
        }
    }
}

/// Fee estimates response
struct FeeEstimates: Codable {
    let estimates: [String: Double] // block target -> sat/vB
    let minimumFee: Double
    let timestamp: Date

    /// Get fee rate for a specific target
    func feeRate(for target: FeeTarget) -> Double? {
        estimates[String(target.rawValue)]
    }

    /// Get recommended fee rates by priority
    var highPriority: Double? { feeRate(for: .nextBlock) }
    var mediumPriority: Double? { feeRate(for: .oneHour) }
    var lowPriority: Double? { feeRate(for: .sixHours) }
}
