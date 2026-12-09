import XCTest
@testable import Blink

final class BleManagerTests: XCTestCase {

    func testEncodeCommandMatchesEsp32FirmwareContract() {
        XCTAssertEqual(String(data: BleCommand.off.encodedData, encoding: .utf8), "0")
        XCTAssertEqual(String(data: BleCommand.blink.encodedData, encoding: .utf8), "1")
        XCTAssertEqual(String(data: BleCommand.solidOn.encodedData, encoding: .utf8), "2")
        XCTAssertEqual(String(data: BleCommand.heartbeat.encodedData, encoding: .utf8), "H")
    }

    func testReconnectBackoffExponentialWithCap() {
        XCTAssertEqual(BleManager.calculateBackoffDelaySeconds(attempt: 1), 2.0)
        XCTAssertEqual(BleManager.calculateBackoffDelaySeconds(attempt: 2), 4.0)
        XCTAssertEqual(BleManager.calculateBackoffDelaySeconds(attempt: 3), 8.0)
        XCTAssertEqual(BleManager.calculateBackoffDelaySeconds(attempt: 4), 16.0)
        XCTAssertEqual(BleManager.calculateBackoffDelaySeconds(attempt: 5), 30.0)
        XCTAssertEqual(BleManager.calculateBackoffDelaySeconds(attempt: 10), 30.0)
    }

    func testWriteQueueBuffersWhileDisconnectedAndEnforcesCap() {
        let manager = BleManager(autoInitializeCentral: false)
        XCTAssertFalse(manager.isConnected)
        XCTAssertEqual(manager.pendingWriteCount, 0)

        for _ in 0..<(BleManager.maxQueueSize + 5) {
            manager.queueWrite(.blink)
        }
        XCTAssertEqual(manager.pendingWriteCount, BleManager.maxQueueSize)

        manager.disconnect()
        XCTAssertEqual(manager.pendingWriteCount, 0)
    }
}
