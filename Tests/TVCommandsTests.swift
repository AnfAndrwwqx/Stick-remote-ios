import XCTest
@testable import RemoteStick

final class TVCommandsTests: XCTestCase {
    private func params(of message: RemoteControlMessage) -> [String: Any] {
        let json = TVCommands.json(for: message)
        let data = Data(json.utf8)
        let root = (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
        XCTAssertEqual(root["method"] as? String, "ms.remote.control")
        return root["params"] as? [String: Any] ?? [:]
    }

    func testKeyClickPayload() {
        let params = params(of: TVCommands.keyMessage(.volumeUp, action: .click))
        XCTAssertEqual(params["Cmd"] as? String, "Click")
        XCTAssertEqual(params["DataOfCmd"] as? String, "KEY_VOLUP")
        XCTAssertEqual(params["Option"] as? String, "false")
        XCTAssertEqual(params["TypeOfRemote"] as? String, "SendRemoteKey")
    }

    func testKeyPressAndRelease() {
        let press = params(of: TVCommands.keyMessage(.left, action: .press))
        let release = params(of: TVCommands.keyMessage(.left, action: .release))
        XCTAssertEqual(press["Cmd"] as? String, "Press")
        XCTAssertEqual(press["DataOfCmd"] as? String, "KEY_LEFT")
        XCTAssertEqual(release["Cmd"] as? String, "Release")
    }

    func testMouseMovePayload() {
        let params = params(of: TVCommands.mouseMoveMessage(dx: 12, dy: -8))
        XCTAssertEqual(params["Cmd"] as? String, "Move")
        XCTAssertEqual(params["TypeOfRemote"] as? String, "ProcessMouseDevice")
        let position = params["Position"] as? [String: Any]
        XCTAssertEqual(position?["x"] as? Int, 12)
        XCTAssertEqual(position?["y"] as? Int, -8)
        XCTAssertEqual(position?["Time"] as? String, "0")
    }

    func testMouseClickPayload() {
        let params = params(of: TVCommands.mouseClickMessage())
        XCTAssertEqual(params["Cmd"] as? String, "Click")
        XCTAssertEqual(params["DataOfCmd"] as? String, "LeftClick")
        XCTAssertEqual(params["TypeOfRemote"] as? String, "ProcessMouseDevice")
    }

    func testInputStringPayloadUsesBase64() {
        let text = "Привет TV"
        let expected = text.data(using: .utf8)?.base64EncodedString()
        let params = params(of: TVCommands.inputStringMessage(text))
        XCTAssertEqual(params["Cmd"] as? String, expected)
        XCTAssertEqual(params["DataOfCmd"] as? String, "base64")
        XCTAssertEqual(params["TypeOfRemote"] as? String, "SendInputString")
    }

    func testInputEndPayload() {
        let params = params(of: TVCommands.inputEndMessage())
        XCTAssertEqual(params["TypeOfRemote"] as? String, "SendInputEnd")
    }

    func testControlURLEncodesNameAndToken() {
        let url = TVCommands.controlURL(ip: " 192.168.1.42 ", appName: "WiFi Remote", token: "abc+/=")
        XCTAssertEqual(url?.scheme, "wss")
        XCTAssertEqual(url?.host, "192.168.1.42")
        XCTAssertEqual(url?.port, 8002)
        XCTAssertEqual(url?.path, "/api/v2/channels/samsung.remote.control")
        XCTAssertEqual(url?.query, "name=V2lGaSBSZW1vdGU%3D&token=abc%2B%2F%3D")
    }

    func testControlURLWithoutToken() {
        let url = TVCommands.controlURL(ip: "10.0.0.5", appName: "A")
        XCTAssertEqual(url?.query, "name=QQ%3D%3D")
    }

    func testLegacyURL() {
        let url = TVCommands.controlURL(ip: "192.168.0.10", legacy: true)
        XCTAssertEqual(url?.scheme, "ws")
        XCTAssertEqual(url?.port, 8001)
    }

    func testLocalIPv4Validation() {
        XCTAssertTrue(TVCommands.isLocalIPv4("192.168.1.42"))
        XCTAssertTrue(TVCommands.isLocalIPv4("10.0.0.1"))
        XCTAssertTrue(TVCommands.isLocalIPv4("172.16.5.4"))
        XCTAssertFalse(TVCommands.isLocalIPv4("8.8.8.8"))
        XCTAssertFalse(TVCommands.isLocalIPv4("example.com"))
        XCTAssertFalse(TVCommands.isLocalIPv4("192.168.1.42:8002"))
    }
}
