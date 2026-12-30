import Foundation

/// Поиск телевизоров Samsung в локальной сети.
enum TVDiscovery {
    static let apiPath = "/api/v2/"

    static func apiURL(for ip: String) -> URL? {
        let host = ip.trimmingCharacters(in: .whitespacesAndNewlines)
        guard TVCommands.isLocalIPv4(host) else { return nil }
        return URL(string: "http://\(host):8001\(apiPath)")
    }

    /// Проверка одного IP: GET http://IP:8001/api/v2/ с таймаутом 1 с.
    static func probe(ip: String, session: URLSession = .shared) async -> TVDevice? {
        guard let url = apiURL(for: ip) else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 1.0
        request.cachePolicy = .reloadIgnoringLocalCacheData
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode) else { return nil }
            return parseDeviceInfo(from: data, ip: ip.trimmingCharacters(in: .whitespacesAndNewlines))
        } catch {
            return nil
        }
    }

    /// Разбор ответа /api/v2/ — оставляем только похожие на Samsung TV.
    static func parseDeviceInfo(from data: Data, ip: String) -> TVDevice? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let info = root["device"] as? [String: Any] ?? root
        let type = (info["type"] as? String) ?? (root["type"] as? String) ?? ""
        let model = (info["modelName"] as? String) ?? (root["modelName"] as? String)
        let wifiMac = (info["wifiMac"] as? String) ?? (info["mac"] as? String) ?? (root["wifiMac"] as? String)
        let name = (info["name"] as? String) ?? (root["name"] as? String)

        guard isSamsungTV(type: type, model: model, wifiMac: wifiMac, name: name) else { return nil }
        let trimmedName = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let displayName = trimmedName.isEmpty ? "Samsung TV" : trimmedName
        return TVDevice(
            name: displayName,
            ipAddress: ip,
            model: model?.trimmingCharacters(in: .whitespacesAndNewlines),
            wifiMac: wifiMac?.trimmingCharacters(in: .whitespacesAndNewlines),
            isOnline: true
        )
    }

    static func isSamsungTV(type: String, model: String?, wifiMac: String?, name: String?) -> Bool {
        let lowerType = type.lowercased()
        if lowerType.contains("samsung") || lowerType.contains("smarttv") || lowerType.contains("tizen") {
            return true
        }
        if let name = name?.lowercased(), name.contains("samsung") {
            return true
        }
        if wifiMac != nil && lowerType.contains("tv") {
            return true
        }
        return false
    }
}
