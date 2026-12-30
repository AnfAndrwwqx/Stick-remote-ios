import Foundation

struct TVResponseEvent: Equatable {
    let event: String
    let token: String?
    let message: String?
}

/// Разбор входящих сообщений канала samsung.remote.control.
enum TVResponseParser {
    static func parse(_ text: String) -> TVResponseEvent? {
        guard let data = text.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let event = root["event"] as? String else {
            return nil
        }
        let payload = root["data"] as? [String: Any]
        let token = payload?["token"] as? String
        let message = (payload?["message"] as? String) ?? (root["message"] as? String)
        return TVResponseEvent(event: event, token: token, message: message)
    }
}
