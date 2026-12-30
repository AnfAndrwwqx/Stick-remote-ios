import Foundation

final class SettingsStore {
    private let defaults: UserDefaults

    private enum Key {
        static let accent = "accentColor"
        static let haptics = "hapticsEnabled"
        static let lastDeviceID = "lastDeviceID"
        static let certificates = "certificateFingerprints"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var accent: AccentColorOption {
        get {
            AccentColorOption(rawValue: defaults.string(forKey: Key.accent) ?? "") ?? .blue
        }
        set {
            defaults.set(newValue.rawValue, forKey: Key.accent)
        }
    }

    var hapticsEnabled: Bool {
        get { defaults.object(forKey: Key.haptics) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.haptics) }
    }

    var lastDeviceID: String? {
        get { defaults.string(forKey: Key.lastDeviceID) }
        set {
            if let value = newValue {
                defaults.set(value, forKey: Key.lastDeviceID)
            } else {
                defaults.removeObject(forKey: Key.lastDeviceID)
            }
        }
    }

    /// Отпечаток SHA-256 сертификата ТВ, привязанный к его локальному IP.
    var certificates: [String: String] {
        get { defaults.dictionary(forKey: Key.certificates) as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: Key.certificates) }
    }

    func fingerprint(for host: String) -> String? {
        certificates[host]
    }

    func setFingerprint(_ value: String, for host: String) {
        var map = certificates
        map[host] = value
        certificates = map
    }

    func clearFingerprint(for host: String) {
        var map = certificates
        map.removeValue(forKey: host)
        certificates = map
    }
}
