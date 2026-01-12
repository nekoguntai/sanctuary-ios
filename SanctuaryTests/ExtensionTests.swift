import XCTest
@testable import Sanctuary

final class StringExtensionTests: XCTestCase {

    // MARK: - Validation Tests

    func testIsValidEmail() {
        XCTAssertTrue("test@example.com".isValidEmail)
        XCTAssertTrue("user.name+tag@domain.co.uk".isValidEmail)

        XCTAssertFalse("invalid".isValidEmail)
        XCTAssertFalse("missing@domain".isValidEmail)
        XCTAssertFalse("@nodomain.com".isValidEmail)
    }

    func testIsValidURL() {
        XCTAssertTrue("https://example.com".isValidURL)
        XCTAssertTrue("http://localhost:4000".isValidURL)

        XCTAssertFalse("not a url".isValidURL)
        XCTAssertFalse("".isValidURL)
    }

    func testIsValidBitcoinAddress() {
        // Valid mainnet addresses
        XCTAssertTrue("bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq".isValidBitcoinAddress)
        XCTAssertTrue("1BvBMSEYstWetqTFn5Au4m4GFg7xJaNVN2".isValidBitcoinAddress)
        XCTAssertTrue("3J98t1WpEZ73CNmQviecrnyiWrnqRhWNLy".isValidBitcoinAddress)

        // Valid testnet addresses
        XCTAssertTrue("tb1qw508d6qejxtdg4y5r3zarvary0c5xw7kxpjzsx".isValidBitcoinAddress)

        // Invalid addresses
        XCTAssertFalse("invalid".isValidBitcoinAddress)
        XCTAssertFalse("".isValidBitcoinAddress)
    }

    func testIsNumeric() {
        XCTAssertTrue("123456".isNumeric)
        XCTAssertTrue("0".isNumeric)

        XCTAssertFalse("123abc".isNumeric)
        XCTAssertFalse("".isNumeric)
        XCTAssertFalse(" ".isNumeric)
    }

    func testIsValidPasscode() {
        XCTAssertTrue("123456".isValidPasscode)
        XCTAssertTrue("000000".isValidPasscode)

        XCTAssertFalse("12345".isValidPasscode)
        XCTAssertFalse("1234567".isValidPasscode)
        XCTAssertFalse("12345a".isValidPasscode)
    }

    // MARK: - Formatting Tests

    func testTruncated() {
        XCTAssertEqual("Hello World".truncated(maxLength: 8), "Hello...")
        XCTAssertEqual("Short".truncated(maxLength: 10), "Short")
    }

    func testTruncatedMiddle() {
        let longString = "abcdefghijklmnopqrstuvwxyz"
        let result = longString.truncatedMiddle(maxLength: 10)

        XCTAssertEqual(result.count, 10)
        XCTAssertTrue(result.contains("..."))
    }

    func testShortBitcoinAddress() {
        let address = "bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq"
        let short = address.shortBitcoinAddress

        XCTAssertTrue(short.count < address.count)
        XCTAssertTrue(short.contains("..."))
        XCTAssertTrue(address.hasPrefix(String(short.prefix(6))))
    }

    func testShortTxid() {
        let txid = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
        let short = txid.shortTxid

        XCTAssertTrue(short.count < txid.count)
        XCTAssertTrue(short.contains("..."))
    }

    // MARK: - Conversion Tests

    func testHexData() {
        XCTAssertNotNil("deadbeef".hexData)
        XCTAssertNotNil("0xdeadbeef".hexData)
        XCTAssertEqual("00".hexData, Data([0x00]))
        XCTAssertEqual("ff".hexData, Data([0xff]))
    }
}

final class URLExtensionTests: XCTestCase {

    func testIsSecure() {
        XCTAssertTrue(URL(string: "https://example.com")!.isSecure)
        XCTAssertFalse(URL(string: "http://example.com")!.isSecure)
    }

    func testIsLocalNetwork() {
        XCTAssertTrue(URL(string: "http://localhost:4000")!.isLocalNetwork)
        XCTAssertTrue(URL(string: "http://127.0.0.1:4000")!.isLocalNetwork)
        XCTAssertTrue(URL(string: "http://192.168.1.100:4000")!.isLocalNetwork)
        XCTAssertTrue(URL(string: "http://server.local:4000")!.isLocalNetwork)

        XCTAssertFalse(URL(string: "https://example.com")!.isLocalNetwork)
    }

    func testIsValidGatewayURL() {
        XCTAssertTrue(URL(string: "https://example.com:4000")!.isValidGatewayURL)
        XCTAssertTrue(URL(string: "http://localhost:4000")!.isValidGatewayURL)

        XCTAssertFalse(URL(string: "ftp://example.com")!.isValidGatewayURL)
    }

    func testNormalizedGatewayURL() {
        let url = URL(string: "https://example.com:4000/")!
        let normalized = url.normalizedGatewayURL

        XCTAssertFalse(normalized.absoluteString.hasSuffix("/"))
    }

    func testGatewayFromString() {
        XCTAssertNotNil(URL.gateway(from: "example.com:4000"))
        XCTAssertNotNil(URL.gateway(from: "https://example.com"))
        XCTAssertNil(URL.gateway(from: "not a url"))
    }
}
