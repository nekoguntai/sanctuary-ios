import Foundation

/// Mobile permission configuration from the gateway
struct MobilePermission: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let walletId: UUID?
    let permissions: PermissionFlags
    let sendLimits: SendLimits?
    let timeRestrictions: TimeRestrictions?
    let enabled: Bool
    let expiresAt: Date?
    let createdAt: Date
    let updatedAt: Date

    /// Whether this permission applies to all wallets
    var isGlobal: Bool {
        walletId == nil
    }

    /// Whether this permission is currently active
    var isActive: Bool {
        guard enabled else { return false }
        if let expiresAt {
            return expiresAt > Date()
        }
        return true
    }
}

/// Permission flags for different actions
struct PermissionFlags: Codable {
    let view: Bool
    let receive: Bool
    let send: Bool
    let manageDevices: Bool

    init(
        view: Bool = true,
        receive: Bool = false,
        send: Bool = false,
        manageDevices: Bool = false
    ) {
        self.view = view
        self.receive = receive
        self.send = send
        self.manageDevices = manageDevices
    }

    /// Permission level description for display
    var levelDescription: String {
        if send && manageDevices {
            return "Full Access"
        } else if send {
            return "Send Enabled"
        } else if receive {
            return "Receive Only"
        } else if view {
            return "View Only"
        } else {
            return "No Access"
        }
    }
}

/// Spending limits
struct SendLimits: Codable {
    let maxPerTransaction: Int64 // sats
    let dailyLimit: Int64 // sats
    let requireWebApproval: Bool
    let currentDailySpent: Int64?
    let dailyLimitResetAt: Date?

    /// Remaining daily allowance
    var remainingDaily: Int64 {
        max(0, dailyLimit - (currentDailySpent ?? 0))
    }

    /// Whether any spending is currently allowed
    var canSpend: Bool {
        remainingDaily > 0
    }

    /// Formatted max per transaction
    func formattedMaxPerTx() -> String {
        BitcoinFormatter.shared.formatSats(maxPerTransaction)
    }

    /// Formatted daily limit
    func formattedDailyLimit() -> String {
        BitcoinFormatter.shared.formatSats(dailyLimit)
    }

    /// Formatted remaining daily
    func formattedRemainingDaily() -> String {
        BitcoinFormatter.shared.formatSats(remainingDaily)
    }
}

/// Time-based restrictions
struct TimeRestrictions: Codable {
    let enabled: Bool
    let allowedDays: [Int] // 0=Sunday, 1=Monday, ..., 6=Saturday
    let startTime: String // "HH:mm"
    let endTime: String // "HH:mm"
    let timezone: String

    /// Check if current time is within allowed window
    var isCurrentlyAllowed: Bool {
        guard enabled else { return true }

        let calendar = Calendar.current
        let now = Date()

        // Check day of week
        let weekday = calendar.component(.weekday, from: now) - 1 // Convert to 0-indexed
        guard allowedDays.contains(weekday) else { return false }

        // Parse times
        guard let startComponents = parseTime(startTime),
              let endComponents = parseTime(endTime) else {
            return true // If we can't parse, allow access
        }

        let currentHour = calendar.component(.hour, from: now)
        let currentMinute = calendar.component(.minute, from: now)
        let currentMinutes = currentHour * 60 + currentMinute

        let startMinutes = startComponents.hour * 60 + startComponents.minute
        let endMinutes = endComponents.hour * 60 + endComponents.minute

        return currentMinutes >= startMinutes && currentMinutes < endMinutes
    }

    /// Get next allowed time window
    var nextAllowedTime: Date? {
        guard enabled, !isCurrentlyAllowed else { return nil }

        let calendar = Calendar.current
        var date = Date()

        // Try next 7 days
        for _ in 0..<7 {
            let weekday = calendar.component(.weekday, from: date) - 1
            if allowedDays.contains(weekday) {
                // Found an allowed day, set to start time
                guard let startComponents = parseTime(startTime) else { return nil }
                var components = calendar.dateComponents([.year, .month, .day], from: date)
                components.hour = startComponents.hour
                components.minute = startComponents.minute
                if let result = calendar.date(from: components), result > Date() {
                    return result
                }
            }
            date = calendar.date(byAdding: .day, value: 1, to: date) ?? date
        }

        return nil
    }

    /// Human-readable schedule description
    var scheduleDescription: String {
        guard enabled else { return "No restrictions" }

        let dayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        let days = allowedDays.sorted().map { dayNames[$0] }.joined(separator: ", ")

        return "\(days) \(startTime)-\(endTime) \(timezone)"
    }

    private func parseTime(_ time: String) -> (hour: Int, minute: Int)? {
        let parts = time.split(separator: ":")
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]) else {
            return nil
        }
        return (hour, minute)
    }
}

/// Pending approval for transactions
struct PendingApproval: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let walletId: UUID
    let amount: Int64
    let destinationAddress: String
    let fee: Int64
    let status: ApprovalStatus
    let createdAt: Date
    let expiresAt: Date
    let approvedBy: UUID?
    let approvedAt: Date?
    let rejectedBy: UUID?
    let rejectedAt: Date?
    let rejectionReason: String?
}

/// Approval status
enum ApprovalStatus: String, Codable {
    case pending
    case approved
    case rejected
    case expired

    var displayName: String {
        switch self {
        case .pending:
            return "Pending Approval"
        case .approved:
            return "Approved"
        case .rejected:
            return "Rejected"
        case .expired:
            return "Expired"
        }
    }

    var iconName: String {
        switch self {
        case .pending:
            return "clock.badge.questionmark"
        case .approved:
            return "checkmark.circle.fill"
        case .rejected:
            return "xmark.circle.fill"
        case .expired:
            return "clock.badge.xmark"
        }
    }
}

/// Mobile permissions response
struct MobilePermissionsResponse: Decodable {
    let permissions: [MobilePermission]
    let effectivePermission: EffectivePermission
}

/// Computed effective permission (combines global and wallet-specific)
struct EffectivePermission: Codable {
    let canView: Bool
    let canReceive: Bool
    let canSend: Bool
    let canManageDevices: Bool
    let maxPerTransaction: Int64?
    let dailyLimit: Int64?
    let remainingDaily: Int64?
    let timeRestricted: Bool
    let currentlyAllowed: Bool
    let nextAllowedTime: Date?

    /// Badge text for permission level
    var badgeText: String {
        if !canView {
            return "No Access"
        } else if canSend {
            if timeRestricted && !currentlyAllowed {
                return "Time Restricted"
            }
            if let remaining = remainingDaily, remaining <= 0 {
                return "Daily Limit Reached"
            }
            return "Full Access"
        } else if canReceive {
            return "Receive Only"
        } else {
            return "View Only"
        }
    }
}

/// Pending approvals response
struct PendingApprovalsResponse: Decodable {
    let approvals: [PendingApproval]
    let total: Int
}

// MARK: - Bitcoin Formatter Helper

/// Helper for formatting Bitcoin amounts
struct BitcoinFormatter {
    static let shared = BitcoinFormatter()

    private let satsPerBTC: Int64 = 100_000_000

    func formatSats(_ sats: Int64) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = ","
        return (formatter.string(from: NSNumber(value: sats)) ?? "\(sats)") + " sats"
    }

    func formatBTC(_ sats: Int64) -> String {
        let btc = Double(sats) / Double(satsPerBTC)
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 8
        return (formatter.string(from: NSNumber(value: btc)) ?? "\(btc)") + " BTC"
    }
}
