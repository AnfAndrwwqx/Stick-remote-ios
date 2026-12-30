import XCTest
@testable import RemoteStick

final class WakeOnLANTests: XCTestCase {
    func testParseMAC() {
        XCTAssertEqual(WakeOnLAN.parseMAC("AA:BB:CC:DD:EE:FF"), [0xAA, 0xBB, 0xCC, 0xDD, 0xEE, 0xFF])
        XCTAssertEqual(WakeOnLAN.parseMAC("aa-bb-cc-dd-ee-ff"), [0xAA, 0xBB, 0xCC, 0xDD, 0xEE, 0xFF])
        XCTAssertNil(WakeOnLAN.parseMAC("not-a-mac"))
        XCTAssertNil(WakeOnLAN.parseMAC("AA:BB:CC:DD:EE"))
    }

    func testMagicPacketStructure() {
        let mac: [UInt8] = [0xAA, 0xBB, 0xCC, 0xDD, 0xEE, 0xFF]
        let packet = WakeOnLAN.buildPacket(mac: mac)
        XCTAssertEqual(packet.count, 102)
        XCTAssertEqual(Array(packet.prefix(6)), [UInt8](repeating: 0xFF, count: 6))
        for repetition in 0..<16 {
            let start = 6 + repetition * 6
            XCTAssertEqual(Array(packet[start..<(start + 6)]), mac)
        }
        XCTAssertTrue(WakeOnLAN.buildPacket(mac: [0x01]).isEmpty)
    }

    func testSubnetBroadcast() {
        XCTAssertEqual(WakeOnLAN.subnetBroadcast(for: "192.168.1.42"), "192.168.1.255")
        XCTAssertNil(WakeOnLAN.subnetBroadcast(for: "invalid"))
    }
}
