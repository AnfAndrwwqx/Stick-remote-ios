import XCTest
@testable import RemoteStick

final class StorageTests: XCTestCase {
    func testKeychainRoundTrip() {
        let account = "com.remotestick.tests.\(UUID().uuidString)"
        XCTAssertNil(KeychainStore.read(for: account))
        KeychainStore.save("token-abc+/=", for: account)
        XCTAssertEqual(KeychainStore.read(for: account), "token-abc+/=")
        KeychainStore.save("token-updated", for: account)
        XCTAssertEqual(KeychainStore.read(for: account), "token-updated")
        KeychainStore.delete(for: account)
        XCTAssertNil(KeychainStore.read(for: account))
    }

    func testSettingsStorePersistence() {
        let defaults = UserDefaults(suiteName: "com.remotestick.tests.settings")!
        defaults.removePersistentDomain(forName: "com.remotestick.tests.settings")
        let store = SettingsStore(defaults: defaults)

        XCTAssertEqual(store.accent, .blue)
        XCTAssertTrue(store.hapticsEnabled)
        store.accent = .purple
        store.hapticsEnabled = false
        store.setFingerprint("aabbcc", for: "192.168.1.42")

        let reloaded = SettingsStore(defaults: defaults)
        XCTAssertEqual(reloaded.accent, .purple)
        XCTAssertFalse(reloaded.hapticsEnabled)
        XCTAssertEqual(reloaded.fingerprint(for: "192.168.1.42"), "aabbcc")
        reloaded.clearFingerprint(for: "192.168.1.42")
        XCTAssertNil(SettingsStore(defaults: defaults).fingerprint(for: "192.168.1.42"))
    }

    func testDeviceStoreUpsertAndRemove() {
        let defaults = UserDefaults(suiteName: "com.remotestick.tests.devices")!
        defaults.removePersistentDomain(forName: "com.remotestick.tests.devices")
        let store = DeviceStore(defaults: defaults)
        let tv = TVDevice(name: "Samsung TV", ipAddress: "192.168.1.42", model: "UE55KU6400")

        store.upsert(tv)
        XCTAssertEqual(store.devices.count, 1)
        store.upsert(TVDevice(id: tv.id, name: "Гостиная", ipAddress: tv.ipAddress,
                              model: "UE55KU6400", wifiMac: nil, isOnline: true, isManual: false))
        XCTAssertEqual(store.devices.count, 1)
        XCTAssertEqual(store.devices.first?.name, "Гостиная")

        store.remove(id: tv.id)
        XCTAssertTrue(store.devices.isEmpty)
    }

    func testDeviceIDUsesMacWhenAvailable() {
        let a = TVDevice(name: "TV", ipAddress: "192.168.1.42", wifiMac: "aa:bb:cc:dd:ee:ff")
        let b = TVDevice(name: "TV", ipAddress: "192.168.1.99", wifiMac: "AA:BB:CC:DD:EE:FF")
        XCTAssertEqual(a.id, b.id)
    }
}
