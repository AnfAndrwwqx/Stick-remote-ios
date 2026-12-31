import Foundation
import Network
import Darwin

/// Ограничение параллельных сетевых запросов.
final class AsyncSemaphore {
    private let lock = NSLock()
    private var value: Int
    private var waiters: [CheckedContinuation<Void, Never>] = []

    init(_ value: Int) {
        self.value = value
    }

    func wait() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            lock.lock()
            if value > 0 {
                value -= 1
                lock.unlock()
                continuation.resume()
            } else {
                waiters.append(continuation)
                lock.unlock()
            }
        }
    }

    func signal() {
        lock.lock()
        if let next = waiters.first {
            waiters.removeFirst()
            lock.unlock()
            next.resume()
        } else {
            value += 1
            lock.unlock()
        }
    }
}

/// Поиск телевизоров Samsung в локальной сети: Bonjour (_airplay._tcp) + скан /24.
enum TVDiscovery {
    static let apiPath = "/api/v2/"
    static let bonjourService = "_airplay._tcp"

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
            let host = ip.trimmingCharacters(in: .whitespacesAndNewlines)
            return parseDeviceInfo(from: data, ip: host)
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

    // MARK: - Сеть

    /// Локальный IPv4-адрес первого не-loopback интерфейса.
    static func localIPv4() -> String? {
        var interfaces: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&interfaces) == 0, let first = interfaces else { return nil }
        defer { freeifaddrs(interfaces) }

        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let current = cursor {
            let ifa = current.pointee
            if let address = ifa.ifa_addr, Int32(address.pointee.sa_family) == AF_INET {
                let sin = address.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee }
                let value = UInt32(bigEndian: sin.sin_addr.s_addr)
                if (value >> 24) & 0xFF != 127 {
                    if let ip = string(from: sin.sin_addr) { return ip }
                }
            }
            cursor = ifa.ifa_next
        }
        return nil
    }

    /// Все хосты 1..254 в /24 подсети given IP.
    static func subnetAddresses(for ip: String) -> [String] {
        var address = sockaddr_in()
        guard ip.withCString({ inet_pton(AF_INET, $0, &address.sin_addr) == 1 }) else { return [] }
        let value = UInt32(bigEndian: address.sin_addr.s_addr)
        let network = value & 0xFFFFFF00
        return (1...254).compactMap { host in
            var inAddr = in_addr(s_addr: UInt32(bigEndian: network + UInt32(host)))
            return string(from: inAddr)
        }
    }

    private static func string(from address: in_addr) -> String? {
        var addr = address
        var buffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
        return withUnsafePointer(to: &addr) { pointer in
            pointer.withMemoryRebound(to: in_addr.self, capacity: 1) { inAddr in
                inet_ntop(AF_INET, inAddr, &buffer, socklen_t(INET_ADDRSTRLEN))
                    .map { String(cString: $0) }
            }
        }
    }

    /// Параллельный скан подсети, не более 30 одновременных запросов.
    static func scanSubnet(session: URLSession = .shared) async -> [TVDevice] {
        guard let localIP = localIPv4() else { return [] }
        let addresses = subnetAddresses(for: localIP)
        let semaphore = AsyncSemaphore(30)
        return await withTaskGroup(of: TVDevice?.self) { group in
            for ip in addresses {
                group.addTask {
                    await semaphore.wait()
                    defer { semaphore.signal() }
                    return await probe(ip: ip, session: session)
                }
            }
            var found: [TVDevice] = []
            for await device in group {
                if let device = device { found.append(device) }
            }
            return found
        }
    }

    /// Имена сервисов _airplay._tcp через NWBrowser.
    static func bonjourServiceNames(timeout: TimeInterval = 2.5) async -> [String] {
        await withCheckedContinuation { (continuation: CheckedContinuation<[String], Never>) in
            let collector = BonjourNamesCollector(continuation: continuation, timeout: timeout)
            collector.start()
        }
    }

    /// Разрешение имени Bonjour в IPv4 через NetService.
    static func resolveBonjourIPs(names: [String], timeout: TimeInterval = 2) async -> [String] {
        let capped = Array(names.prefix(20))
        return await withTaskGroup(of: [String].self) { group in
            for name in capped {
                group.addTask {
                    await withCheckedContinuation { (continuation: CheckedContinuation<[String], Never>) in
                        let resolver = NetServiceResolver(continuation: continuation)
                        resolver.start(name: name, timeout: timeout)
                    }
                }
            }
            var ips: Set<String> = []
            for await resolved in group { ips.formUnion(resolved) }
            return Array(ips)
        }
    }

    /// Полный поиск: Bonjour и /24 скан работают параллельно.
    static func discover(session: URLSession = .shared) async -> [TVDevice] {
        async let bonjourNames = bonjourServiceNames()
        async let subnetDevices = scanSubnet(session: session)

        let names = await bonjourNames
        let subnet = await subnetDevices
        let bonjourIPs = await resolveBonjourIPs(names: names)
        let knownIPs = Set(subnet.map { $0.ipAddress })

        let semaphore = AsyncSemaphore(10)
        let extras = await withTaskGroup(of: TVDevice?.self) { group in
            for ip in bonjourIPs where !knownIPs.contains(ip) {
                group.addTask {
                    await semaphore.wait()
                    defer { semaphore.signal() }
                    return await probe(ip: ip, session: session)
                }
            }
            var found: [TVDevice] = []
            for await device in group {
                if let device = device { found.append(device) }
            }
            return found
        }
        return mergeDevices(subnet + extras)
    }

    static func mergeDevices(_ devices: [TVDevice]) -> [TVDevice] {
        var byID: [String: TVDevice] = [:]
        for device in devices {
            if let existing = byID[device.id] {
                if existing.model == nil && device.model != nil {
                    byID[device.id] = device
                }
            } else {
                byID[device.id] = device
            }
        }
        return byID.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

private final class BonjourNamesCollector: NSObject {
    private static let retainLock = NSLock()
    private static var active: [ObjectIdentifier: BonjourNamesCollector] = [:]

    private let continuation: CheckedContinuation<[String], Never>
    private let timeout: TimeInterval
    private let lock = NSLock()
    private var names: Set<String> = []
    private var browser: NWBrowser?
    private var finished = false

    init(continuation: CheckedContinuation<[String], Never>, timeout: TimeInterval) {
        self.continuation = continuation
        self.timeout = timeout
        super.init()
    }

    func start() {
        Self.retainLock.lock()
        Self.active[ObjectIdentifier(self)] = self
        Self.retainLock.unlock()

        let browser = NWBrowser(
            for: .bonjour(type: TVDiscovery.bonjourService, domain: "local."),
            using: .tcp
        )
        self.browser = browser
        browser.start(queue: .global())

        let deadline = Date().addingTimeInterval(timeout)
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.poll(until: deadline)
        }
    }

    private func poll(until deadline: Date) {
        if Date() >= deadline || finished {
            finish()
            return
        }
        if let results = browser?.browseResults {
            lock.lock()
            for result in results {
                if case .service(let name, _, _, _) = result.endpoint {
                    names.insert(name)
                }
            }
            lock.unlock()
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.2) { [weak self] in
            self?.poll(until: deadline)
        }
    }

    private func finish() {
        lock.lock()
        guard !finished else {
            lock.unlock()
            return
        }
        finished = true
        let result = Array(names)
        lock.unlock()

        browser?.cancel()
        browser = nil

        Self.retainLock.lock()
        Self.active.removeValue(forKey: ObjectIdentifier(self))
        Self.retainLock.unlock()
        continuation.resume(returning: result)
    }
}

private final class NetServiceResolver: NSObject, NetServiceDelegate {
    private static let lock = NSLock()
    private static var active: [ObjectIdentifier: NetServiceResolver] = [:]

    private let continuation: CheckedContinuation<[String], Never>
    private var service: NetService?
    private var timer: DispatchSourceTimer?
    private var finished = false

    init(continuation: CheckedContinuation<[String], Never>) {
        self.continuation = continuation
        super.init()
    }

    func start(name: String, timeout: TimeInterval) {
        Self.lock.lock()
        Self.active[ObjectIdentifier(self)] = self
        Self.lock.unlock()

        let netService = NetService(domain: "local.", type: "_airplay._tcp.", name: name)
        service = netService
        netService.delegate = self
        netService.resolve(withTimeout: timeout)

        let source = DispatchSource.makeTimerSource(queue: .global())
        source.schedule(deadline: .now() + timeout)
        source.setEventHandler { [weak self] in self?.finish([]) }
        source.resume()
        timer = source
    }

    func netServiceDidResolveAddress(_ sender: NetService) {
        finish(Self.ipv4Addresses(from: sender.addresses ?? []))
    }

    func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber]) {
        finish([])
    }

    private func finish(_ ips: [String]) {
        Self.lock.lock()
        guard !finished else {
            Self.lock.unlock()
            return
        }
        finished = true
        Self.active.removeValue(forKey: ObjectIdentifier(self))
        Self.lock.unlock()

        timer?.cancel()
        timer = nil
        service?.stop()
        service = nil
        continuation.resume(returning: ips)
    }

    private static func ipv4Addresses(from addresses: [Data]) -> [String] {
        var result: [String] = []
        for data in addresses {
            let ip = data.withUnsafeBytes { raw -> String? in
                guard let base = raw.baseAddress else { return nil }
                let family = Int32(base.assumingMemoryBound(to: sockaddr.self).pointee.sa_family)
                guard family == AF_INET else { return nil }
                let sin = base.assumingMemoryBound(to: sockaddr_in.self).pointee
                var addr = sin.sin_addr
                var buffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
                return withUnsafePointer(to: &addr) { pointer in
                    pointer.withMemoryRebound(to: in_addr.self, capacity: 1) { inAddr in
                        inet_ntop(AF_INET, inAddr, &buffer, socklen_t(INET_ADDRSTRLEN))
                            .map { String(cString: $0) }
                    }
                }
            }
            if let ip = ip { result.append(ip) }
        }
        return result
    }
}

@MainActor
final class DiscoveryModel: ObservableObject {
    @Published private(set) var foundDevices: [TVDevice] = []
    @Published private(set) var isScanning = false
    private var scanTask: Task<Void, Never>?

    func scan() {
        scanTask?.cancel()
        isScanning = true
        foundDevices = []
        scanTask = Task { @MainActor in
            let devices = await TVDiscovery.discover()
            guard !Task.isCancelled else { return }
            foundDevices = devices
            isScanning = false
        }
    }

    func stop() {
        scanTask?.cancel()
        scanTask = nil
        isScanning = false
    }
}
