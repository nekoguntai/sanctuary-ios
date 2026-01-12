import Foundation
import OSLog

/// Manages mobile permissions fetched from the gateway
@MainActor
final class PermissionManager: ObservableObject {
    /// Shared instance
    static let shared = PermissionManager()

    // MARK: - Published State

    @Published private(set) var permissions: [MobilePermission] = []
    @Published private(set) var effectivePermission: EffectivePermission?
    @Published private(set) var isLoading = false
    @Published private(set) var lastError: Error?
    @Published private(set) var pendingApprovals: [PendingApproval] = []

    // MARK: - Private Properties

    private let logger = Logger(subsystem: "com.sanctuary.wallet", category: "PermissionManager")
    private let cache = PermissionCache()

    /// How often to refresh permissions (5 minutes)
    private let refreshInterval: TimeInterval = 300

    /// Last fetch time
    private var lastFetchTime: Date?

    // MARK: - Initialization

    private init() {}

    // MARK: - Permission Fetching

    /// Fetch permissions from the gateway
    func fetchPermissions(force: Bool = false) async {
        // Skip if recently fetched (unless forced)
        if !force, let lastFetch = lastFetchTime,
           Date().timeIntervalSince(lastFetch) < refreshInterval {
            return
        }

        isLoading = true
        lastError = nil

        do {
            let response: MobilePermissionsResponse = try await APIClient.shared.request(.mobilePermissions)

            permissions = response.permissions
            effectivePermission = response.effectivePermission

            // Cache the effective permission
            cache.cachePermission(response.effectivePermission)

            lastFetchTime = Date()
            logger.info("Fetched \(response.permissions.count) permission rules")
        } catch {
            logger.error("Failed to fetch permissions: \(error.localizedDescription)")
            lastError = error

            // Use cached permission if available
            if let cached = cache.getCachedPermission() {
                effectivePermission = cached
                logger.info("Using cached permission")
            }
        }

        isLoading = false
    }

    /// Fetch permissions for a specific wallet
    func fetchPermissions(for walletId: UUID) async -> EffectivePermission? {
        do {
            let response: MobilePermissionsResponse = try await APIClient.shared.request(
                .mobilePermissionsForWallet(walletId: walletId)
            )
            return response.effectivePermission
        } catch {
            logger.error("Failed to fetch wallet permissions: \(error.localizedDescription)")
            return nil
        }
    }

    /// Fetch pending approvals
    func fetchPendingApprovals() async {
        do {
            let response: PendingApprovalsResponse = try await APIClient.shared.request(.pendingApprovals)
            pendingApprovals = response.approvals
            logger.info("Fetched \(response.approvals.count) pending approvals")
        } catch {
            logger.error("Failed to fetch pending approvals: \(error.localizedDescription)")
        }
    }

    // MARK: - Permission Checking

    /// Check if user can perform an action
    func canPerform(_ action: PermissionAction) -> PermissionCheckResult {
        guard let effective = effectivePermission else {
            return .denied(reason: "Permissions not loaded")
        }

        switch action {
        case .view:
            return effective.canView ? .allowed : .denied(reason: "View access is disabled")

        case .receive:
            if !effective.canReceive {
                return .denied(reason: "Receive access is disabled")
            }
            return .allowed

        case .send(let amount):
            return checkSendPermission(effective, amount: amount)

        case .manageDevices:
            return effective.canManageDevices ? .allowed : .denied(reason: "Device management is disabled")
        }
    }

    /// Check send permission with amount
    private func checkSendPermission(_ effective: EffectivePermission, amount: Int64?) -> PermissionCheckResult {
        // Basic send permission
        if !effective.canSend {
            return .denied(reason: "Send access is disabled")
        }

        // Time restrictions
        if effective.timeRestricted && !effective.currentlyAllowed {
            if let nextTime = effective.nextAllowedTime {
                return .timeRestricted(nextAllowedTime: nextTime)
            }
            return .denied(reason: "Send access is time-restricted")
        }

        // Amount checks
        if let amount {
            // Per-transaction limit
            if let maxPerTx = effective.maxPerTransaction, amount > maxPerTx {
                return .amountExceeded(max: maxPerTx, requested: amount)
            }

            // Daily limit
            if let remaining = effective.remainingDaily, amount > remaining {
                return .dailyLimitExceeded(remaining: remaining, requested: amount)
            }
        }

        return .allowed
    }

    /// Check if a specific amount can be sent
    func canSend(amount: Int64) -> PermissionCheckResult {
        canPerform(.send(amount: amount))
    }

    // MARK: - Cache Management

    /// Clear cached permissions
    func clearCache() {
        cache.clear()
        permissions = []
        effectivePermission = nil
        pendingApprovals = []
        lastFetchTime = nil
    }
}

// MARK: - Permission Actions

enum PermissionAction {
    case view
    case receive
    case send(amount: Int64?)
    case manageDevices
}

// MARK: - Permission Check Result

enum PermissionCheckResult {
    case allowed
    case denied(reason: String)
    case timeRestricted(nextAllowedTime: Date)
    case amountExceeded(max: Int64, requested: Int64)
    case dailyLimitExceeded(remaining: Int64, requested: Int64)
    case approvalRequired

    var isAllowed: Bool {
        if case .allowed = self { return true }
        return false
    }

    var errorMessage: String? {
        switch self {
        case .allowed:
            return nil
        case .denied(let reason):
            return reason
        case .timeRestricted(let nextTime):
            let formatter = RelativeDateTimeFormatter()
            return "Send available \(formatter.localizedString(for: nextTime, relativeTo: Date()))"
        case .amountExceeded(let max, _):
            return "Amount exceeds limit of \(BitcoinFormatter.shared.formatSats(max))"
        case .dailyLimitExceeded(let remaining, _):
            return "Daily limit exceeded. \(BitcoinFormatter.shared.formatSats(remaining)) remaining"
        case .approvalRequired:
            return "This transaction requires approval"
        }
    }

    /// Map to permission error code (for consistency with API)
    var errorCode: PermissionErrorCode? {
        switch self {
        case .allowed:
            return nil
        case .denied:
            return .permissionDenied
        case .timeRestricted:
            return .timeRestricted
        case .amountExceeded:
            return .amountExceeded
        case .dailyLimitExceeded:
            return .dailyLimitExceeded
        case .approvalRequired:
            return .approvalRequired
        }
    }
}

// MARK: - Permission Cache

private final class PermissionCache {
    private let key = "cached.effectivePermission"

    func cachePermission(_ permission: EffectivePermission) {
        if let data = try? JSONEncoder().encode(permission) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func getCachedPermission() -> EffectivePermission? {
        guard let data = UserDefaults.standard.data(forKey: key) else {
            return nil
        }
        return try? JSONDecoder().decode(EffectivePermission.self, from: data)
    }

    func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
