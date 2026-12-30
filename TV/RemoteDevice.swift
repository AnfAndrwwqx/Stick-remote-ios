import Foundation

/// Описание телевизора в списке устройств и для сохранения.
struct TVDevice: Identifiable, Codable, Equatable, Hashable {
    let id: String
    var name: String
    var ipAddress: String
    var model: String?
    var wifiMac: String?
    var isOnline: Bool
    var isManual: Bool

    init(
        id: String? = nil,
        name: String,
        ipAddress: String,
        model: String? = nil,
        wifiMac: String? = nil,
        isOnline: Bool = true,
        isManual: Bool = false
    ) {
        self.id = id ?? Self.makeID(ipAddress: ipAddress, wifiMac: wifiMac)
        self.name = name
        self.ipAddress = ipAddress
        self.model = model
        self.wifiMac = wifiMac
        self.isOnline = isOnline
        self.isManual = isManual
    }

    static func makeID(ipAddress: String, wifiMac: String?) -> String {
        if let mac = wifiMac?.trimmingCharacters(in: .whitespacesAndNewlines),
           !mac.isEmpty {
            return "mac:" + mac.uppercased()
        }
        return "ip:" + ipAddress.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Состояние соединения с телевизором.
enum ConnectionState: Equatable {
    case disconnected
    case connecting
    case waitingForApproval
    case connected
    case failed(String)

    var title: String {
        switch self {
        case .disconnected: return "Нет связи"
        case .connecting: return "Подключение…"
        case .waitingForApproval: return "Ожидание разрешения"
        case .connected: return "Подключено"
        case .failed: return "Нет связи"
        }
    }

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }

    var isBusy: Bool {
        switch self {
        case .connecting, .waitingForApproval: return true
        default: return false
        }
    }

    var detail: String? {
        switch self {
        case .waitingForApproval:
            return "Нажмите «Разрешить» на телевизоре"
        case .failed(let message):
            return message
        default:
            return nil
        }
    }
}

/// Протокол устройства: позволяет позже добавить другие марки ТВ.
protocol RemoteDevice: AnyObject {
    var id: String { get }
    var name: String { get }
    var ipAddress: String { get }
    var connectionState: ConnectionState { get }

    func connect(to device: TVDevice)
    func disconnect()
    func sendKey(_ key: TVKey, action: KeyAction)
    func sendMouseMove(dx: Int, dy: Int)
    func sendMouseClick()
    func sendText(_ text: String)
    func sendTextEnd()
}
