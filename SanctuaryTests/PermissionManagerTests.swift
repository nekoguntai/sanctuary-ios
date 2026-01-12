import XCTest
@testable import Sanctuary

final class PermissionManagerTests: XCTestCase {

    // MARK: - Permission Check Result Tests

    func testPermissionCheckResultAllowed() {
        let result = PermissionCheckResult.allowed
        XCTAssertTrue(result.isAllowed)
        XCTAssertNil(result.errorMessage)
        XCTAssertNil(result.errorCode)
    }

    func testPermissionCheckResultDenied() {
        let result = PermissionCheckResult.denied(reason: "Test reason")
        XCTAssertFalse(result.isAllowed)
        XCTAssertNotNil(result.errorMessage)
        XCTAssertEqual(result.errorCode, .permissionDenied)
    }

    func testPermissionCheckResultTimeRestricted() {
        let nextTime = Date().addingTimeInterval(3600)
        let result = PermissionCheckResult.timeRestricted(nextAllowedTime: nextTime)
        XCTAssertFalse(result.isAllowed)
        XCTAssertNotNil(result.errorMessage)
        XCTAssertEqual(result.errorCode, .timeRestricted)
    }

    func testPermissionCheckResultAmountExceeded() {
        let result = PermissionCheckResult.amountExceeded(max: 100_000, requested: 200_000)
        XCTAssertFalse(result.isAllowed)
        XCTAssertNotNil(result.errorMessage)
        XCTAssertEqual(result.errorCode, .amountExceeded)
    }

    func testPermissionCheckResultDailyLimitExceeded() {
        let result = PermissionCheckResult.dailyLimitExceeded(remaining: 50_000, requested: 100_000)
        XCTAssertFalse(result.isAllowed)
        XCTAssertNotNil(result.errorMessage)
        XCTAssertEqual(result.errorCode, .dailyLimitExceeded)
    }

    func testPermissionCheckResultApprovalRequired() {
        let result = PermissionCheckResult.approvalRequired
        XCTAssertFalse(result.isAllowed)
        XCTAssertNotNil(result.errorMessage)
        XCTAssertEqual(result.errorCode, .approvalRequired)
    }

    // MARK: - Wallet Permission Tests

    func testWalletPermissionBadge() {
        let walletId = UUID()

        // Default permission (full access)
        let fullAccess = WalletPermission(walletId: walletId)
        XCTAssertEqual(fullAccess.badge, .fullAccess)
    }

    func testWalletPermissionFromEffective() {
        let walletId = UUID()
        let effective = EffectivePermission(
            canView: true,
            canReceive: true,
            canSend: false,
            canManageDevices: false,
            maxPerTransaction: nil,
            dailyLimit: nil,
            remainingDaily: nil,
            timeRestricted: false,
            currentlyAllowed: true,
            nextAllowedTime: nil
        )

        let permission = WalletPermission(walletId: walletId, from: effective)

        XCTAssertTrue(permission.canView)
        XCTAssertTrue(permission.canReceive)
        XCTAssertFalse(permission.canSend)
        XCTAssertEqual(permission.badge, .receiveOnly)
    }

    // MARK: - Permission Badge Tests

    func testPermissionBadgeColors() {
        XCTAssertEqual(PermissionBadge.fullAccess.color, "green")
        XCTAssertEqual(PermissionBadge.viewOnly.color, "blue")
        XCTAssertEqual(PermissionBadge.receiveOnly.color, "yellow")
        XCTAssertEqual(PermissionBadge.timeRestricted.color, "orange")
        XCTAssertEqual(PermissionBadge.noAccess.color, "red")
    }

    func testPermissionBadgeIcons() {
        XCTAssertEqual(PermissionBadge.fullAccess.iconName, "checkmark.shield.fill")
        XCTAssertEqual(PermissionBadge.viewOnly.iconName, "eye.fill")
        XCTAssertEqual(PermissionBadge.noAccess.iconName, "lock.fill")
    }

    // MARK: - Spending Limit Info Tests

    func testSpendingLimitUsageProgress() {
        let limits = SpendingLimitInfo(
            maxPerTransaction: 100_000,
            dailyLimit: 500_000,
            remainingDaily: 250_000
        )

        XCTAssertEqual(limits.dailyUsageProgress, 0.5, accuracy: 0.01)
        XCTAssertTrue(limits.canSpend)
    }

    func testSpendingLimitNoRemaining() {
        let limits = SpendingLimitInfo(
            maxPerTransaction: 100_000,
            dailyLimit: 500_000,
            remainingDaily: 0
        )

        XCTAssertEqual(limits.dailyUsageProgress, 1.0, accuracy: 0.01)
        XCTAssertFalse(limits.canSpend)
    }
}
