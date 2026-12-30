import Foundation

final class DeviceStore {
    private let defaults: UserDefaults
    private let storageKey = "savedDevices"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var devices: [TVDevice] {
        get {
            guard let data = defaults.data(forKey: storageKey) else { return [] }
            return (try? JSONDecoder().decode([TVDevice].self, from: data)) ?? []
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            defaults.set(data, forKey: storageKey)
        }
    }

    func upsert(_ device: TVDevice) {
        var all = devices
        if let index = all.firstIndex(where: { $0.id == device.id }) {
            all[index] = device
        } else {
            all.append(device)
        }
        devices = all
    }

    func remove(id: String) {
        devices.removeAll { $0.id == id }
    }
}
