import SwiftUI

@MainActor
final class AppState: ObservableObject {
    enum Tab: String, CaseIterable {
        case remote
        case touchpad
        case keyboard
    }

    @Published var accent: AccentColorOption = .blue
    @Published var hapticsEnabled: Bool = true
    @Published var devices: [TVDevice] = [
        TVDevice(name: "Samsung TV", ipAddress: "192.168.1.42",
                 model: "UE55KU6400", wifiMac: "AA:BB:CC:DD:EE:FF", isOnline: true),
        TVDevice(name: "Samsung TV (спальня)", ipAddress: "192.168.1.73",
                 model: "UE43J5500", wifiMac: "11:22:33:44:55:66", isOnline: true)
    ]
    @Published var lastDeviceID: String?
    @Published var selectedDevice: TVDevice?
    @Published var activeTab: Tab = .remote
    @Published var showSettings = false
    @Published var showAddDevice = false
    @Published var touchpadFullscreen = false

    let client = TVClient()

    var accentColor: Color { accent.color }

    func selectDevice(_ device: TVDevice) {
        lastDeviceID = device.id
        selectedDevice = device
        activeTab = .remote
        client.connect(to: device)
    }

    func closeRemote() {
        client.disconnect()
        selectedDevice = nil
        touchpadFullscreen = false
    }
}
