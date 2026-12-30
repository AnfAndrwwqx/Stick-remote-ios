import Foundation
import Darwin

enum TVKey: String {
    case up = "KEY_UP"
    case down = "KEY_DOWN"
    case left = "KEY_LEFT"
    case right = "KEY_RIGHT"
    case enter = "KEY_ENTER"
    case back = "KEY_RETURN"
    case home = "KEY_HOME"
    case menu = "KEY_MENU"
    case volumeUp = "KEY_VOLUP"
    case volumeDown = "KEY_VOLDOWN"
    case mute = "KEY_MUTE"
    case channelUp = "KEY_CHUP"
    case channelDown = "KEY_CHDOWN"
    case channelList = "KEY_CH_LIST"
    case power = "KEY_POWER"
}

enum KeyAction: String {
    case click = "Click"
    case press = "Press"
    case release = "Release"
}

/// JSON-сообщение протокола дистанционного управления Samsung Tizen.
struct RemoteControlMessage: Encodable {
    let method: String
    let params: Params

    struct Params: Encodable {
        let cmd: String
        let dataOfCmd: String?
        let option: String?
        let typeOfRemote: String
        let position: Position?

        enum CodingKeys: String, CodingKey {
            case cmd = "Cmd"
            case dataOfCmd = "DataOfCmd"
            case option = "Option"
            case typeOfRemote = "TypeOfRemote"
            case position = "Position"
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(cmd, forKey: .cmd)
            try container.encodeIfPresent(dataOfCmd, forKey: .dataOfCmd)
            try container.encodeIfPresent(option, forKey: .option)
            try container.encode(typeOfRemote, forKey: .typeOfRemote)
            try container.encodeIfPresent(position, forKey: .position)
        }
    }

    struct Position: Encodable {
        let x: Int
        let y: Int
        let time: String

        enum CodingKeys: String, CodingKey {
            case x
            case y
            case time = "Time"
        }
    }

    enum CodingKeys: String, CodingKey {
        case method
        case params
    }
}

enum TVCommands {
    static let appName = "WiFi Remote"
    static let pairingMessage = "Нажмите «Разрешить» на телевизоре"
    static let unauthorizedMessage = "Доступ не разрешён. На телевизоре откройте «Настройки → Общие → Сеть → Управление устройствами», разрешите WiFi Remote и нажмите «Переподключить»."

    static func json(for message: RemoteControlMessage) -> String {
        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(message),
              let string = String(data: data, encoding: .utf8) else { return "" }
        return string
    }

    static func keyMessage(_ key: TVKey, action: KeyAction = .click) -> RemoteControlMessage {
        RemoteControlMessage(
            method: "ms.remote.control",
            params: .init(
                cmd: action.rawValue,
                dataOfCmd: key.rawValue,
                option: "false",
                typeOfRemote: "SendRemoteKey",
                position: nil
            )
        )
    }

    static func mouseMoveMessage(dx: Int, dy: Int) -> RemoteControlMessage {
        RemoteControlMessage(
            method: "ms.remote.control",
            params: .init(
                cmd: "Move",
                dataOfCmd: nil,
                option: nil,
                typeOfRemote: "ProcessMouseDevice",
                position: .init(x: dx, y: dy, time: "0")
            )
        )
    }

    /// Команда LeftClick для тачпада.
    static func mouseClickMessage() -> RemoteControlMessage {
        RemoteControlMessage(
            method: "ms.remote.control",
            params: .init(
                cmd: "Click",
                dataOfCmd: "LeftClick",
                option: nil,
                typeOfRemote: "ProcessMouseDevice",
                position: nil
            )
        )
    }

    static func inputStringMessage(_ text: String) -> RemoteControlMessage {
        let encoded = text.data(using: .utf8)?.base64EncodedString() ?? ""
        return RemoteControlMessage(
            method: "ms.remote.control",
            params: .init(
                cmd: encoded,
                dataOfCmd: "base64",
                option: "false",
                typeOfRemote: "SendInputString",
                position: nil
            )
        )
    }

    static func inputEndMessage() -> RemoteControlMessage {
        RemoteControlMessage(
            method: "ms.remote.control",
            params: .init(
                cmd: "",
                dataOfCmd: "",
                option: "false",
                typeOfRemote: "SendInputEnd",
                position: nil
            )
        )
    }

    /// Адрес WebSocket. Для старых моделей используется `ws://IP:8001` (legacy).
    static func controlURL(
        ip: String,
        appName: String = TVCommands.appName,
        token: String? = nil,
        legacy: Bool = false
    ) -> URL? {
        let host = ip.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !host.isEmpty else { return nil }
        let scheme = legacy ? "ws" : "wss"
        let port = legacy ? 8001 : 8002
        let encodedName = (appName.data(using: .utf8) ?? Data()).base64EncodedString()
        var urlString = "\(scheme)://\(host):\(port)/api/v2/channels/samsung.remote.control?name=\(percentEncode(encodedName))"
        if let token = token, !token.isEmpty {
            urlString += "&token=\(percentEncode(token))"
        }
        return URL(string: urlString)
    }

    /// Жёсткое percent-кодирование: base64 может содержать `+`, `/` и `=`.
    static func percentEncode(_ value: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
    }

    /// Проверка, что хост — локальный IPv4 (самоподписанный сертификат допускается только для него).
    static func isLocalIPv4(_ host: String) -> Bool {
        var address = sockaddr_in()
        let parsed = host.withCString { inet_pton(AF_INET, $0, &address.sin_addr) == 1 }
        guard parsed else { return false }
        let value = UInt32(bigEndian: address.sin_addr.s_addr)
        let first = (value >> 24) & 0xFF
        let second = (value >> 16) & 0xFF
        if first == 10 { return true }
        if first == 172 && (16...31).contains(second) { return true }
        if first == 192 && second == 168 { return true }
        if first == 127 { return true }
        return false
    }
}
