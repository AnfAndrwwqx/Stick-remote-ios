import XCTest
@testable import RemoteStick

final class TVDiscoveryTests: XCTestCase {
    func testParseSamsungDeviceInfo() {
        let json = #"{"device":{"type":"Samsung SmartTV","name":"Гостиная","modelName":"UE55KU6400","wifiMac":"AA:BB:CC:DD:EE:FF"},"version":"2.0"}"#
        let device = TVDiscovery.parseDeviceInfo(from: Data(json.utf8), ip: "192.168.1.42")
        XCTAssertNotNil(device)
        XCTAssertEqual(device?.name, "Гостиная")
        XCTAssertEqual(device?.model, "UE55KU6400")
        XCTAssertEqual(device?.wifiMac, "AA:BB:CC:DD:EE:FF")
        XCTAssertEqual(device?.ipAddress, "192.168.1.42")
    }

    func testRejectNonSamsungDevice() {
        let json = #"{"device":{"type":"Apple TV","name":"Apple TV","modelName":"AppleTV6,2"}}"#
        XCTAssertNil(TVDiscovery.parseDeviceInfo(from: Data(json.utf8), ip: "192.168.1.10"))
    }

    func testInvalidJSONReturnsNil() {
        XCTAssertNil(TVDiscovery.parseDeviceInfo(from: Data("oops".utf8), ip: "192.168.1.10"))
    }

    func testAPIURLRejectsRemoteHost() {
        XCTAssertEqual(TVDiscovery.apiURL(for: "192.168.1.42")?.absoluteString, "http://192.168.1.42:8001/api/v2/")
        XCTAssertNil(TVDiscovery.apiURL(for: "8.8.8.8"))
        XCTAssertNil(TVDiscovery.apiURL(for: "example.com"))
    }

    func testSubnetAddresses() {
        let addresses = TVDiscovery.subnetAddresses(for: "192.168.1.42")
        XCTAssertEqual(addresses.count, 254)
        XCTAssertEqual(addresses.first, "192.168.1.1")
        XCTAssertEqual(addresses.last, "192.168.1.254")
        XCTAssertTrue(TVDiscovery.subnetAddresses(for: "not-an-ip").isEmpty)
    }

    func testMergeDevicesDeduplicatesByID() {
        let a = TVDevice(name: "TV", ipAddress: "192.168.1.42")
        let b = TVDevice(name: "TV (Updated)", ipAddress: "192.168.1.42", model: "UE55KU6400")
        let merged = TVDiscovery.mergeDevices([a, b])
        XCTAssertEqual(merged.count, 1)
        XCTAssertEqual(merged.first?.model, "UE55KU6400")
    }
}
