import XCTest
@testable import Sanctuary

final class KeychainServiceTests: XCTestCase {
    let keychain = KeychainService.shared

    override func tearDownWithError() throws {
        // Clean up after tests
        try? keychain.deleteAll()
    }

    // MARK: - Basic Operations

    func testSaveAndRetrieve() throws {
        let testValue = "test_value_123"

        try keychain.save(testValue, for: .accessToken)
        let retrieved = try keychain.retrieve(for: .accessToken)

        XCTAssertEqual(retrieved, testValue)
    }

    func testDelete() throws {
        let testValue = "to_be_deleted"

        try keychain.save(testValue, for: .accessToken)
        try keychain.delete(for: .accessToken)

        let retrieved = try keychain.retrieve(for: .accessToken)
        XCTAssertNil(retrieved)
    }

    func testOverwrite() throws {
        let firstValue = "first_value"
        let secondValue = "second_value"

        try keychain.save(firstValue, for: .accessToken)
        try keychain.save(secondValue, for: .accessToken)

        let retrieved = try keychain.retrieve(for: .accessToken)
        XCTAssertEqual(retrieved, secondValue)
    }

    // MARK: - Typed Accessors

    func testAccessToken() throws {
        let token = "jwt_token_abc123"

        try keychain.saveAccessToken(token)
        let retrieved = keychain.getAccessToken()

        XCTAssertEqual(retrieved, token)
    }

    func testRefreshToken() throws {
        let token = "refresh_token_xyz789"

        try keychain.saveRefreshToken(token)
        let retrieved = keychain.getRefreshToken()

        XCTAssertEqual(retrieved, token)
    }

    func testGatewayURL() throws {
        let url = URL(string: "https://gateway.example.com:4000")!

        try keychain.saveGatewayURL(url)
        let retrieved = keychain.getGatewayURL()

        XCTAssertEqual(retrieved, url)
    }

    func testUserId() throws {
        let userId = UUID()

        try keychain.saveUserId(userId)
        let retrieved = keychain.getUserId()

        XCTAssertEqual(retrieved, userId)
    }

    func testBiometricEnabled() throws {
        XCTAssertFalse(keychain.isBiometricEnabled())

        try keychain.saveBiometricEnabled(true)
        XCTAssertTrue(keychain.isBiometricEnabled())

        try keychain.saveBiometricEnabled(false)
        XCTAssertFalse(keychain.isBiometricEnabled())
    }

    // MARK: - Clear Auth Data

    func testClearAuthData() throws {
        try keychain.saveAccessToken("access")
        try keychain.saveRefreshToken("refresh")
        try keychain.saveUserId(UUID())

        keychain.clearAuthData()

        XCTAssertNil(keychain.getAccessToken())
        XCTAssertNil(keychain.getRefreshToken())
        XCTAssertNil(keychain.getUserId())
    }

    func testDeleteAll() throws {
        try keychain.saveAccessToken("access")
        try keychain.saveRefreshToken("refresh")
        try keychain.saveGatewayURL(URL(string: "https://example.com")!)

        try keychain.deleteAll()

        XCTAssertNil(keychain.getAccessToken())
        XCTAssertNil(keychain.getRefreshToken())
        XCTAssertNil(keychain.getGatewayURL())
    }
}
