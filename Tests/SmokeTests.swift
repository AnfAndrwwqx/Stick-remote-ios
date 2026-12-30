import XCTest
@testable import RemoteStick

final class SmokeTests: XCTestCase {
    func testConnectionStateTitles() {
        XCTAssertEqual(ConnectionState.connected.title, "Подключено")
        XCTAssertEqual(ConnectionState.connecting.title, "Подключение…")
        XCTAssertEqual(ConnectionState.disconnected.title, "Нет связи")
    }
}
