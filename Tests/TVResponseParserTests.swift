import XCTest
@testable import RemoteStick

final class TVResponseParserTests: XCTestCase {
    func testConnectEventExtractsToken() {
        let json = #"{"event":"ms.channel.connect","data":{"token":"1234567890","clients":[{"name":"WiFi Remote"}]}}"#
        let event = TVResponseParser.parse(json)
        XCTAssertEqual(event?.event, "ms.channel.connect")
        XCTAssertEqual(event?.token, "1234567890")
    }

    func testUnauthorizedEvent() {
        let json = #"{"event":"ms.channel.unauthorized","data":{"message":"Not allowed"}}"#
        let event = TVResponseParser.parse(json)
        XCTAssertEqual(event?.event, "ms.channel.unauthorized")
        XCTAssertEqual(event?.message, "Not allowed")
    }

    func testMalformedJSONReturnsNil() {
        XCTAssertNil(TVResponseParser.parse("not json"))
        XCTAssertNil(TVResponseParser.parse(#"{"data":{}}"#))
        XCTAssertNil(TVResponseParser.parse(#"[]"#))
    }
}
