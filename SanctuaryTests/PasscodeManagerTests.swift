import XCTest
@testable import Sanctuary

final class PasscodeManagerTests: XCTestCase {
    let passcode = PasscodeManager.shared

    override func tearDownWithError() throws {
        passcode.clearPasscode()
    }

    // MARK: - Passcode Setup

    func testSetPasscode() throws {
        XCTAssertFalse(passcode.isPasscodeSet)

        try passcode.setPasscode("123456")

        XCTAssertTrue(passcode.isPasscodeSet)
    }

    func testInvalidPasscodeFormat() {
        // Too short
        XCTAssertThrowsError(try passcode.setPasscode("12345"))

        // Too long
        XCTAssertThrowsError(try passcode.setPasscode("1234567"))

        // Non-numeric
        XCTAssertThrowsError(try passcode.setPasscode("12345a"))
    }

    // MARK: - Verification

    func testVerifyCorrectPasscode() throws {
        try passcode.setPasscode("654321")

        XCTAssertTrue(passcode.verifyPasscode("654321"))
    }

    func testVerifyIncorrectPasscode() throws {
        try passcode.setPasscode("111111")

        XCTAssertFalse(passcode.verifyPasscode("222222"))
    }

    func testFailedAttemptsIncrement() throws {
        try passcode.setPasscode("123456")

        XCTAssertEqual(passcode.failedAttempts, 0)

        _ = passcode.verifyPasscode("wrong1")
        XCTAssertEqual(passcode.failedAttempts, 1)

        _ = passcode.verifyPasscode("wrong2")
        XCTAssertEqual(passcode.failedAttempts, 2)
    }

    func testFailedAttemptsResetOnSuccess() throws {
        try passcode.setPasscode("123456")

        _ = passcode.verifyPasscode("wrong1")
        _ = passcode.verifyPasscode("wrong2")
        XCTAssertEqual(passcode.failedAttempts, 2)

        _ = passcode.verifyPasscode("123456")
        XCTAssertEqual(passcode.failedAttempts, 0)
    }

    // MARK: - Lockout

    func testLockoutAfterMaxAttempts() throws {
        try passcode.setPasscode("123456")

        XCTAssertFalse(passcode.isLockedOut)

        // Max failed attempts
        for _ in 0..<PasscodeManager.maxFailedAttempts {
            _ = passcode.verifyPasscode("wrong!")
        }

        XCTAssertTrue(passcode.isLockedOut)
        XCTAssertGreaterThan(passcode.remainingLockoutTime, 0)
    }

    func testVerifyFailsDuringLockout() throws {
        try passcode.setPasscode("123456")

        // Trigger lockout
        for _ in 0..<PasscodeManager.maxFailedAttempts {
            _ = passcode.verifyPasscode("wrong!")
        }

        // Even correct passcode should fail during lockout
        XCTAssertFalse(passcode.verifyPasscode("123456"))
    }

    // MARK: - Change Passcode

    func testChangePasscode() throws {
        try passcode.setPasscode("111111")

        try passcode.changePasscode(from: "111111", to: "222222")

        XCTAssertFalse(passcode.verifyPasscode("111111"))
        XCTAssertTrue(passcode.verifyPasscode("222222"))
    }

    func testChangePasscodeWithWrongCurrent() throws {
        try passcode.setPasscode("111111")

        XCTAssertThrowsError(try passcode.changePasscode(from: "wrong!", to: "222222"))

        // Original passcode should still work
        XCTAssertTrue(passcode.verifyPasscode("111111"))
    }

    // MARK: - Remove Passcode

    func testRemovePasscode() throws {
        try passcode.setPasscode("123456")
        XCTAssertTrue(passcode.isPasscodeSet)

        try passcode.removePasscode("123456")

        XCTAssertFalse(passcode.isPasscodeSet)
    }

    func testRemovePasscodeWithWrongCurrent() throws {
        try passcode.setPasscode("123456")

        XCTAssertThrowsError(try passcode.removePasscode("wrong!"))

        XCTAssertTrue(passcode.isPasscodeSet)
    }
}
