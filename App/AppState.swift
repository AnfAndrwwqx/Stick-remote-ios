import SwiftUI

@MainActor
final class AppState: ObservableObject {
    enum Tab: String, CaseIterable {
        case remote
        case touchpad
        case keyboard
    }

    private let settings: SettingsStore
    private let deviceStore: DeviceStore

    @Published var accent: AccentColorOption {
        didSet { settings.accent = accent }
    }
    @Published var hapticsEnabled: Bool {
        didSet { settings.hapticsEnabled = hapticsEnabled }
    }
    @Published var devices: [TVDevice] {
        didSet { deviceStore.devices = devices }
    }
    @Published var lastDeviceID: String? {
        didSet { settings.lastDeviceID = lastDeviceID }
    }
    @Published var selectedDevice: TVDevice?
    @Published var activeTab: Tab = .remote
    @Published var showSettings = false
    @Published var showAddDevice = false
    @Published var touchpadFullscreen = false

    let client: TVClient

    init(settings: SettingsStore = SettingsStore(), deviceStore: DeviceStore = DeviceStore()) {
        self.settings = settings
        self.deviceStore = deviceStore
        self.client = TVClient(settings: settings)
        self.accent = settings.accent
        self.hapticsEnabled = settings.hapticsEnabled
        self.devices = deviceStore.devices
        self.lastDeviceID = settings.lastDeviceID
    }

    var accentColor: Color { accent.color }

    func sendKey(_ key: TVKey, action: KeyAction = .click) {
        Haptics.tap(enabled: hapticsEnabled)
        client.sendKey(key, action: action)
    }

    /// После перезапуска приложение само подключается к последнему выбранному ТВ.
    func restoreSession() {
        guard let id = lastDeviceID,
              let device = devices.first(where: { $0.id == id }) else { return }
        selectDevice(device)
    }

    func addDevice(_ device: TVDevice) {
        var saved = device
        saved.isOnline = true
        if let index = devices.firstIndex(where: { $0.id == saved.id }) {
            devices[index] = saved
        } else {
            devices.append(saved)
        }
        selectDevice(saved)
    }

    func removeDevice(_ device: TVDevice) {
        devices.removeAll { $0.id == device.id }
        if lastDeviceID == device.id {
            lastDeviceID = nil
        }
        if selectedDevice?.id == device.id {
            closeRemote()
        }
    }

    func updateOnlineStatus(deviceID: String, isOnline: Bool) {
        guard let index = devices.firstIndex(where: { $0.id == deviceID }),
              devices[index].isOnline != isOnline else { return }
        devices[index].isOnline = isOnline
    }

    func selectDevice(_ device: TVDevice) {
        lastDeviceID = device.id
        selectedDevice = device
        activeTab = .remote
        touchpadFullscreen = false
        if let mac = device.wifiMac {
            WakeOnLAN.send(mac: mac, ip: device.ipAddress)
        }
        client.connect(to: device)
    }

    func closeRemote() {
        client.disconnect()
        selectedDevice = nil
        touchpadFullscreen = false
    }
}
