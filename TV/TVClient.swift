import Foundation

/// Клиент протокола Samsung Tizen: WebSocket, сопряжение, токен, переподключение.
@MainActor
final class TVClient: ObservableObject, RemoteDevice {
    @Published private(set) var connectionState: ConnectionState = .disconnected
    @Published private(set) var certificateMismatch = false

    private(set) var device: TVDevice?
    private let settings: SettingsStore
    private var session: URLSession?
    private var webSocketTask: URLSessionWebSocketTask?
    private var receiveTask: Task<Void, Never>?
    private var reconnectTask: Task<Void, Never>?
    private var connectionAttempt: UInt64 = 0
    private var shouldAutoReconnect = false
    private var backoff: UInt64 = 1
    private var pendingFingerprint: String?

    var id: String { device?.id ?? "" }
    var name: String { device?.name ?? "Samsung TV" }
    var ipAddress: String { device?.ipAddress ?? "" }

    init(settings: SettingsStore = SettingsStore()) {
        self.settings = settings
    }

    func connect(to device: TVDevice) {
        teardown()
        self.device = device
        self.certificateMismatch = false
        self.backoff = 1
        self.shouldAutoReconnect = true
        connectionAttempt &+= 1
        let attempt = connectionAttempt
        Task { @MainActor in
            await self.attemptConnection(attempt: attempt, useLegacy: false, allowLegacyFallback: true)
        }
    }

    func reconnect() {
        guard let device = device else { return }
        connect(to: device)
    }

    /// Пользователь подтвердил новый отпечаток сертификата ТВ.
    func acceptNewCertificate() {
        guard let device = device else { return }
        if let fingerprint = pendingFingerprint {
            settings.setFingerprint(fingerprint, for: device.ipAddress)
        }
        connect(to: device)
    }

    func disconnect() {
        shouldAutoReconnect = false
        connectionAttempt &+= 1
        teardown()
        certificateMismatch = false
        pendingFingerprint = nil
        device = nil
        connectionState = .disconnected
    }

    func sendKey(_ key: TVKey, action: KeyAction) {
        send(TVCommands.keyMessage(key, action: action))
    }

    func sendMouseMove(dx: Int, dy: Int) {
        send(TVCommands.mouseMoveMessage(dx: dx, dy: dy))
    }

    func sendMouseClick() {
        send(TVCommands.mouseClickMessage())
    }

    func sendText(_ text: String) {
        send(TVCommands.inputStringMessage(text))
    }

    func sendTextEnd() {
        send(TVCommands.inputEndMessage())
    }

    // MARK: - Подключение

    private func attemptConnection(attempt: UInt64, useLegacy: Bool, allowLegacyFallback: Bool) async {
        guard let device = device, attempt == connectionAttempt else { return }
        connectionState = .connecting

        let token = KeychainStore.read(for: device.id)
        let host = device.ipAddress
        let knownFingerprint = pendingFingerprint ?? settings.fingerprint(for: host)
        let trust = TVCertificateTrust(
            host: host,
            knownFingerprint: knownFingerprint,
            onNewFingerprint: { [weak self] fingerprint in
                Task { @MainActor in self?.settings.setFingerprint(fingerprint, for: host) }
            },
            onMismatch: { [weak self] fingerprint in
                Task { @MainActor in
                    guard let self = self, attempt == self.connectionAttempt else { return }
                    self.pendingFingerprint = fingerprint
                    self.certificateMismatch = true
                    self.shouldAutoReconnect = false
                    self.connectionState = .failed("Отпечаток сертификата телевизора изменился. Проверьте, что вы подключаетесь к своему ТВ.")
                }
            },
            onInvalidHost: { [weak self] in
                Task { @MainActor in
                    guard let self = self, attempt == self.connectionAttempt else { return }
                    self.connectionState = .failed("Недопустимый адрес или сертификат телевизора.")
                }
            }
        )

        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 10
        configuration.timeoutIntervalForResource = 30
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        let urlSession = URLSession(configuration: configuration, delegate: trust, delegateQueue: nil)
        session = urlSession

        guard let url = TVCommands.controlURL(ip: host, token: token, legacy: useLegacy) else {
            connectionState = .failed("Некорректный IP-адрес телевизора.")
            return
        }

        let task = urlSession.webSocketTask(with: url)
        webSocketTask = task
        task.resume()
        connectionState = .waitingForApproval
        startReceiveLoop(task: task, attempt: attempt, allowLegacyFallback: allowLegacyFallback)
    }

    private func startReceiveLoop(task: URLSessionWebSocketTask, attempt: UInt64, allowLegacyFallback: Bool) {
        receiveTask = Task { @MainActor in
            var legacyTried = false
            let timeoutTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 45_000_000_000)
                guard !Task.isCancelled, attempt == self.connectionAttempt,
                      self.connectionState == .waitingForApproval else { return }
                self.shouldAutoReconnect = false
                self.teardown()
                self.connectionState = .failed("Телевизор не ответил. Проверьте, что ТВ включён и подключён к той же Wi-Fi сети.")
            }
            defer { timeoutTask.cancel() }

            while !Task.isCancelled && attempt == connectionAttempt {
                do {
                    let message = try await task.receive()
                    guard attempt == connectionAttempt else { return }
                    switch message {
                    case .string(let text):
                        handleMessage(text, attempt: attempt)
                    case .data(let data):
                        if let text = String(data: data, encoding: .utf8) {
                            handleMessage(text, attempt: attempt)
                        }
                    @unknown default:
                        break
                    }
                } catch {
                    guard attempt == connectionAttempt, !Task.isCancelled else { return }
                    if !connectionState.isConnected && !certificateMismatch && allowLegacyFallback && !legacyTried {
                        legacyTried = true
                        teardown()
                        await attemptConnection(attempt: attempt, useLegacy: true, allowLegacyFallback: false)
                        return
                    }
                    handleDisconnect(attempt: attempt)
                    return
                }
            }
        }
    }

    private func handleMessage(_ text: String, attempt: UInt64) {
        guard let event = TVResponseParser.parse(text) else { return }
        switch event.event {
        case "ms.channel.connect":
            backoff = 1
            certificateMismatch = false
            pendingFingerprint = nil
            connectionState = .connected
            if let token = event.token, !token.isEmpty, let device = device {
                KeychainStore.save(token, for: device.id)
            }
        case "ms.channel.unauthorized":
            if let device = device {
                KeychainStore.delete(for: device.id)
            }
            shouldAutoReconnect = false
            teardown()
            connectionState = .failed(TVCommands.unauthorizedMessage)
        case "ms.channel.close", "ms.channel.disconnect":
            handleDisconnect(attempt: attempt)
        default:
            break
        }
    }

    private func handleDisconnect(attempt: UInt64) {
        guard attempt == connectionAttempt, !certificateMismatch else { return }
        teardown()
        if shouldAutoReconnect {
            connectionState = .connecting
            scheduleReconnect(attempt: attempt)
        } else {
            connectionState = .failed("Нет связи с телевизором. Проверьте Wi-Fi и нажмите «Переподключить».")
        }
    }

    private func scheduleReconnect(attempt: UInt64) {
        reconnectTask = Task { @MainActor in
            let delay = backoff
            backoff = min(backoff * 2, 10)
            try? await Task.sleep(nanoseconds: delay * 1_000_000_000)
            guard !Task.isCancelled, attempt == self.connectionAttempt,
                  self.shouldAutoReconnect, let device = self.device else { return }
            await self.attemptConnection(attempt: attempt, useLegacy: false, allowLegacyFallback: true)
        }
    }

    private func send(_ message: RemoteControlMessage) {
        guard let task = webSocketTask, connectionState.isConnected else { return }
        let text = TVCommands.json(for: message)
        Task { @MainActor in
            try? await task.send(.string(text))
        }
    }

    private func teardown() {
        receiveTask?.cancel()
        receiveTask = nil
        reconnectTask?.cancel()
        reconnectTask = nil
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        webSocketTask = nil
        session?.invalidateAndCancel()
        session = nil
    }
}
