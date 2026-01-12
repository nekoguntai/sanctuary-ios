import XCTest
@testable import Sanctuary

final class ModelTests: XCTestCase {

    // MARK: - Network Tests

    func testNetworkDisplayNames() {
        XCTAssertEqual(Network.mainnet.displayName, "Mainnet")
        XCTAssertEqual(Network.testnet.displayName, "Testnet")
        XCTAssertEqual(Network.signet.displayName, "Signet")
        XCTAssertEqual(Network.regtest.displayName, "Regtest")
    }

    func testNetworkIsTestNetwork() {
        XCTAssertFalse(Network.mainnet.isTestNetwork)
        XCTAssertTrue(Network.testnet.isTestNetwork)
        XCTAssertTrue(Network.signet.isTestNetwork)
        XCTAssertTrue(Network.regtest.isTestNetwork)
    }

    // MARK: - Script Type Tests

    func testScriptTypeDisplayNames() {
        XCTAssertEqual(ScriptType.p2wpkh.displayName, "Native SegWit (P2WPKH)")
        XCTAssertEqual(ScriptType.p2tr.displayName, "Taproot (P2TR)")
    }

    func testScriptTypeIsTaproot() {
        XCTAssertTrue(ScriptType.p2tr.isTaproot)
        XCTAssertFalse(ScriptType.p2wpkh.isTaproot)
        XCTAssertFalse(ScriptType.p2pkh.isTaproot)
    }

    // MARK: - Transaction Status Tests

    func testTransactionStatusDisplayNames() {
        XCTAssertEqual(TransactionStatus.pending.displayName, "Pending")
        XCTAssertEqual(TransactionStatus.confirmed.displayName, "Confirmed")
        XCTAssertEqual(TransactionStatus.failed.displayName, "Failed")
    }

    // MARK: - Transaction Type Tests

    func testTransactionTypeDisplayNames() {
        XCTAssertEqual(TransactionType.received.displayName, "Received")
        XCTAssertEqual(TransactionType.sent.displayName, "Sent")
        XCTAssertEqual(TransactionType.selfTransfer.displayName, "Self Transfer")
    }

    // MARK: - Fee Target Tests

    func testFeeTargetDisplayNames() {
        XCTAssertNotNil(FeeTarget.nextBlock.displayName)
        XCTAssertNotNil(FeeTarget.oneHour.displayName)
        XCTAssertNotNil(FeeTarget.oneDay.displayName)
    }

    func testFeeTargetPriority() {
        XCTAssertEqual(FeeTarget.nextBlock.priority, .high)
        XCTAssertEqual(FeeTarget.oneHour.priority, .medium)
        XCTAssertEqual(FeeTarget.oneDay.priority, .low)
    }

    // MARK: - Address Type Tests

    func testAddressTypeDisplayNames() {
        XCTAssertEqual(AddressType.receive.displayName, "Receive")
        XCTAssertEqual(AddressType.change.displayName, "Change")
    }

    // MARK: - Permission Error Code Tests

    func testPermissionErrorCodeUserMessages() {
        for code in PermissionErrorCode.allCases {
            XCTAssertFalse(code.userMessage.isEmpty)
            XCTAssertFalse(code.iconName.isEmpty)
        }
    }

    // MARK: - Bitcoin Formatter Tests

    func testBitcoinFormatterSats() {
        let formatter = BitcoinFormatter.shared

        XCTAssertTrue(formatter.formatSats(100_000).contains("100,000"))
        XCTAssertTrue(formatter.formatSats(100_000).contains("sats"))
    }

    func testBitcoinFormatterBTC() {
        let formatter = BitcoinFormatter.shared

        XCTAssertTrue(formatter.formatBTC(100_000_000).contains("1"))
        XCTAssertTrue(formatter.formatBTC(100_000_000).contains("BTC"))

        XCTAssertTrue(formatter.formatBTC(50_000_000).contains("0.5"))
    }
}
