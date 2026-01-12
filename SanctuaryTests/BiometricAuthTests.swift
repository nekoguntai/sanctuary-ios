import XCTest
@testable import Sanctuary

final class BiometricAuthTests: XCTestCase {
    let biometric = BiometricAuth.shared

    // Note: Most biometric tests can only verify availability check logic
    // Actual authentication tests require physical device interaction

    func testBiometricTypeDisplayName() {
        XCTAssertEqual(BiometricAuth.BiometricType.none.displayName, "None")
        XCTAssertEqual(BiometricAuth.BiometricType.touchID.displayName, "Touch ID")
        XCTAssertEqual(BiometricAuth.BiometricType.faceID.displayName, "Face ID")
        XCTAssertEqual(BiometricAuth.BiometricType.opticID.displayName, "Optic ID")
    }

    func testBiometricTypeIconName() {
        XCTAssertEqual(BiometricAuth.BiometricType.none.iconName, "lock")
        XCTAssertEqual(BiometricAuth.BiometricType.touchID.iconName, "touchid")
        XCTAssertEqual(BiometricAuth.BiometricType.faceID.iconName, "faceid")
        XCTAssertEqual(BiometricAuth.BiometricType.opticID.iconName, "opticid")
    }

    func testShouldUseBiometric() {
        // On simulator, biometrics are not available
        // This test verifies the logic flow, not actual biometric availability
        if !biometric.isBiometricAvailable {
            XCTAssertFalse(biometric.shouldUseBiometric)
        }
    }
}

// MARK: - Biometric Error Tests

final class BiometricErrorTests: XCTestCase {

    func testErrorDescriptions() {
        XCTAssertNotNil(BiometricError.notAvailable("Test").errorDescription)
        XCTAssertNotNil(BiometricError.notEnrolled.errorDescription)
        XCTAssertNotNil(BiometricError.authenticationFailed.errorDescription)
        XCTAssertNotNil(BiometricError.userCancelled.errorDescription)
        XCTAssertNotNil(BiometricError.userFallback.errorDescription)
        XCTAssertNotNil(BiometricError.lockedOut.errorDescription)
        XCTAssertNotNil(BiometricError.passcodeNotSet.errorDescription)
        XCTAssertNotNil(BiometricError.unknown("Test").errorDescription)
    }

    func testShouldFallbackToPasscode() {
        XCTAssertTrue(BiometricError.userFallback.shouldFallbackToPasscode)
        XCTAssertTrue(BiometricError.authenticationFailed.shouldFallbackToPasscode)
        XCTAssertTrue(BiometricError.lockedOut.shouldFallbackToPasscode)

        XCTAssertFalse(BiometricError.notAvailable("Test").shouldFallbackToPasscode)
        XCTAssertFalse(BiometricError.notEnrolled.shouldFallbackToPasscode)
        XCTAssertFalse(BiometricError.userCancelled.shouldFallbackToPasscode)
    }
}
