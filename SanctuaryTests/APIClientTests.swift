import XCTest
@testable import Sanctuary

final class APIClientTests: XCTestCase {

    // MARK: - Endpoint Tests

    func testEndpointPaths() {
        // Auth endpoints
        XCTAssertEqual(Endpoint.login.path, "auth/login")
        XCTAssertEqual(Endpoint.refresh.path, "auth/refresh")
        XCTAssertEqual(Endpoint.logout.path, "auth/logout")
        XCTAssertEqual(Endpoint.me.path, "auth/me")

        // Wallet endpoints
        XCTAssertEqual(Endpoint.wallets.path, "wallets")

        let walletId = UUID()
        XCTAssertTrue(Endpoint.wallet(id: walletId).path.contains(walletId.uuidString.lowercased()))
        XCTAssertTrue(Endpoint.transactions(walletId: walletId).path.contains("transactions"))
        XCTAssertTrue(Endpoint.addresses(walletId: walletId).path.contains("addresses"))

        // Bitcoin endpoints
        XCTAssertEqual(Endpoint.bitcoinStatus.path, "bitcoin/status")
        XCTAssertEqual(Endpoint.fees.path, "bitcoin/fees")

        // Price endpoint
        XCTAssertEqual(Endpoint.price.path, "price")

        // Permission endpoints
        XCTAssertEqual(Endpoint.mobilePermissions.path, "mobile/permissions")
    }

    func testEndpointMethods() {
        // GET methods
        XCTAssertEqual(Endpoint.wallets.method, .get)
        XCTAssertEqual(Endpoint.me.method, .get)
        XCTAssertEqual(Endpoint.bitcoinStatus.method, .get)
        XCTAssertEqual(Endpoint.price.method, .get)

        // POST methods
        XCTAssertEqual(Endpoint.login.method, .post)
        XCTAssertEqual(Endpoint.refresh.method, .post)
        XCTAssertEqual(Endpoint.logout.method, .post)

        // PATCH methods
        XCTAssertEqual(Endpoint.updatePreferences.method, .patch)
        XCTAssertEqual(Endpoint.updateLabel(id: UUID()).method, .patch)

        // DELETE methods
        XCTAssertEqual(Endpoint.deleteLabel(id: UUID()).method, .delete)
    }

    func testEndpointAuthRequirements() {
        // Login doesn't require auth
        XCTAssertFalse(Endpoint.login.requiresAuth)

        // Most endpoints require auth
        XCTAssertTrue(Endpoint.me.requiresAuth)
        XCTAssertTrue(Endpoint.wallets.requiresAuth)
        XCTAssertTrue(Endpoint.mobilePermissions.requiresAuth)
    }

    // MARK: - API Config Tests

    func testAPIConfigURL() {
        let baseURL = URL(string: "https://example.com:4000")!
        let config = APIConfig(baseURL: baseURL)

        let endpointURL = config.url(for: .login)

        XCTAssertTrue(endpointURL.absoluteString.contains("/api/v1/"))
        XCTAssertTrue(endpointURL.absoluteString.contains("auth/login"))
    }

    func testAPIConfigFromString() {
        let config = APIConfig(urlString: "https://example.com:4000")
        XCTAssertNotNil(config)

        let invalidConfig = APIConfig(urlString: "not a url")
        XCTAssertNil(invalidConfig)
    }

    func testDefaultHeaders() {
        let headers = APIConfig.defaultHeaders

        XCTAssertEqual(headers["Content-Type"], "application/json")
        XCTAssertEqual(headers["Accept"], "application/json")
        XCTAssertEqual(headers["X-Platform"], "iOS")
        XCTAssertNotNil(headers["X-App-Version"])
    }
}
