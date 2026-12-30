import SwiftUI

struct AddDeviceView: View {
    @EnvironmentObject var appState: AppState
    @State private var ipInput = ""
    @State private var isConnecting = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                HeaderIconButton(systemImage: "chevron.left") {
                    appState.showAddDevice = false
                }
                Spacer()
                Text("Добавить устройство")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                Color.clear.frame(width: 38, height: 38)
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Найденные телевизоры")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(AppTheme.secondary)
                        Text("Поиск устройств появится на следующем этапе")
                            .font(.system(size: 14))
                            .foregroundColor(AppTheme.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .themedCard(accent: appState.accentColor)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Ввести IP вручную")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(AppTheme.secondary)
                        HStack(spacing: 10) {
                            TextField("192.168.1.42", text: $ipInput)
                                .keyboardType(.decimalPad)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .font(.system(size: 16))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .frame(height: 50)
                                .background(AppTheme.cardRaised)
                                .cornerRadius(12)
                            Button {
                                Task { await connectManually() }
                            } label: {
                                Text(isConnecting ? "…" : "Подключить")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14)
                                    .frame(height: 50)
                                    .background(appState.accentColor)
                                    .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                            .disabled(isConnecting)
                        }
                        if let errorMessage = errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 13))
                                .foregroundColor(AppTheme.warning)
                        }
                        Text("IP-адрес телевизора можно посмотреть в его сетевых настройках")
                            .font(.system(size: 12))
                            .foregroundColor(AppTheme.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
            HomeIndicator()
        }
    }

    private func connectManually() async {
        let ip = Self.normalizeIP(ipInput)
        guard TVCommands.isLocalIPv4(ip) else {
            errorMessage = "Введите корректный локальный IP-адрес, например 192.168.1.42"
            return
        }
        isConnecting = true
        errorMessage = nil
        let found = await TVDiscovery.probe(ip: ip)
        let device = found ?? TVDevice(name: "Samsung TV", ipAddress: ip, isManual: true)
        isConnecting = false
        appState.addDevice(device)
        appState.showAddDevice = false
    }

    static func normalizeIP(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["http://", "https://", "ws://", "wss://"] {
            if text.lowercased().hasPrefix(prefix) {
                text = String(text.dropFirst(prefix.count))
            }
        }
        return text.split(separator: "/").first.map(String.init) ?? text
    }
}
