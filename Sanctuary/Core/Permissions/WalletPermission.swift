import Foundation

/// Local representation of wallet permission status
struct WalletPermission {
    let walletId: UUID
    let canView: Bool
    let canReceive: Bool
    let canSend: Bool
    let canManageDevices: Bool
    let spendingLimits: SpendingLimitInfo?
    let timeRestrictions: TimeRestrictionInfo?

    /// Initialize with defaults (full access)
    init(walletId: UUID) {
        self.walletId = walletId
        self.canView = true
        self.canReceive = true
        self.canSend = true
        self.canManageDevices = true
        self.spendingLimits = nil
        self.timeRestrictions = nil
    }

    /// Initialize from effective permission
    init(walletId: UUID, from effective: EffectivePermission) {
        self.walletId = walletId
        self.canView = effective.canView
        self.canReceive = effective.canReceive
        self.canSend = effective.canSend
        self.canManageDevices = effective.canManageDevices

        if let maxPerTx = effective.maxPerTransaction,
           let dailyLimit = effective.dailyLimit {
            self.spendingLimits = SpendingLimitInfo(
                maxPerTransaction: maxPerTx,
                dailyLimit: dailyLimit,
                remainingDaily: effective.remainingDaily ?? dailyLimit
            )
        } else {
            self.spendingLimits = nil
        }

        if effective.timeRestricted {
            self.timeRestrictions = TimeRestrictionInfo(
                isRestricted: true,
                isCurrentlyAllowed: effective.currentlyAllowed,
                nextAllowedTime: effective.nextAllowedTime
            )
        } else {
            self.timeRestrictions = nil
        }
    }

    /// Permission level badge
    var badge: PermissionBadge {
        if !canView {
            return .noAccess
        } else if !canSend {
            if !canReceive {
                return .viewOnly
            }
            return .receiveOnly
        } else if let time = timeRestrictions, time.isRestricted && !time.isCurrentlyAllowed {
            return .timeRestricted
        } else if let limits = spendingLimits, limits.remainingDaily <= 0 {
            return .limitReached
        } else if spendingLimits != nil || timeRestrictions != nil {
            return .limited
        }
        return .fullAccess
    }
}

// MARK: - Spending Limit Info

struct SpendingLimitInfo {
    let maxPerTransaction: Int64
    let dailyLimit: Int64
    let remainingDaily: Int64

    /// Progress towards daily limit (0.0 to 1.0)
    var dailyUsageProgress: Double {
        let spent = dailyLimit - remainingDaily
        return min(1.0, Double(spent) / Double(dailyLimit))
    }

    /// Whether any spending is available
    var canSpend: Bool {
        remainingDaily > 0
    }

    /// Formatted max per transaction
    var formattedMaxPerTx: String {
        BitcoinFormatter.shared.formatSats(maxPerTransaction)
    }

    /// Formatted daily limit
    var formattedDailyLimit: String {
        BitcoinFormatter.shared.formatSats(dailyLimit)
    }

    /// Formatted remaining daily
    var formattedRemaining: String {
        BitcoinFormatter.shared.formatSats(remainingDaily)
    }
}

// MARK: - Time Restriction Info

struct TimeRestrictionInfo {
    let isRestricted: Bool
    let isCurrentlyAllowed: Bool
    let nextAllowedTime: Date?

    /// Formatted countdown to next allowed time
    var countdownText: String? {
        guard let nextTime = nextAllowedTime else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: nextTime, relativeTo: Date())
    }
}

// MARK: - Permission Badge

enum PermissionBadge: String {
    case fullAccess = "Full Access"
    case limited = "Limited"
    case viewOnly = "View Only"
    case receiveOnly = "Receive Only"
    case timeRestricted = "Time Restricted"
    case limitReached = "Limit Reached"
    case noAccess = "No Access"

    var iconName: String {
        switch self {
        case .fullAccess:
            return "checkmark.shield.fill"
        case .limited:
            return "exclamationmark.shield.fill"
        case .viewOnly:
            return "eye.fill"
        case .receiveOnly:
            return "arrow.down.circle.fill"
        case .timeRestricted:
            return "clock.fill"
        case .limitReached:
            return "exclamationmark.triangle.fill"
        case .noAccess:
            return "lock.fill"
        }
    }

    var color: String {
        switch self {
        case .fullAccess:
            return "green"
        case .limited, .receiveOnly:
            return "yellow"
        case .viewOnly:
            return "blue"
        case .timeRestricted, .limitReached:
            return "orange"
        case .noAccess:
            return "red"
        }
    }
}
