import Foundation

/// Заглушка на этапе 2: логика WebSocket появится на этапе 3.
@MainActor
final class TVClient: ObservableObject, RemoteDevice {
    @Published private(set) var connectionState: ConnectionState = .connected
    private(set) var device: TVDevice?

    var id: String { device?.id ?? "" }
    var name: String { device?.name ?? "Samsung TV" }
    var ipAddress: String { device?.ipAddress ?? "" }

    func connect(to device: TVDevice) {
        self.device = device
        connectionState = .connected
    }

    func disconnect() {
        device = nil
        connectionState = .disconnected
    }

    func sendKey(_ key: TVKey, action: KeyAction) {}
    func sendMouseMove(dx: Int, dy: Int) {}
    func sendMouseClick() {}
    func sendText(_ text: String) {}
    func sendTextEnd() {}
}
