import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var showConnectionDetails = false
    @State private var showAbout = false

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    themeCard
                    connectionCard
                    vibrationRow
                    aboutRow
                    if appState.selectedDevice != nil {
                        disconnectButton
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 20)
            }
            HomeIndicator()
        }
    }

    private var header: some View {
        HStack {
            HeaderIconButton(systemImage: "chevron.left") {
                appState.showSettings = false
            }
            Spacer()
            Text("Настройки")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
            Spacer()
            Color.clear.frame(width: 38, height: 38)
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
    }

    private var themeCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Цветовая тема")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                Text("Выберите основной цвет приложения")
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.secondary)
            }
            HStack {
                ForEach(AccentColorOption.allCases) { option in
                    Button {
                        Haptics.selection(enabled: appState.hapticsEnabled)
                        appState.accent = option
                    } label: {
                        Circle()
                            .fill(option.color)
                            .frame(width: 36, height: 36)
                            .overlay(
                                Circle()
                                    .stroke(
                                        appState.accent == option ? Color.white : Color.clear,
                                        lineWidth: 2.5
                                    )
                                    .padding(-3)
                            )
                            .shadow(color: option.color.opacity(0.4), radius: 8)
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 2)
        }
        .padding(16)
        .themedCard(accent: appState.accentColor)
    }

    private var connectionCard: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation { showConnectionDetails.toggle() }
            } label: {
                HStack(spacing: 12) {
                    Circle()
                        .fill(AppTheme.cardRaised)
                        .frame(width: 38, height: 38)
                        .overlay(
                            Image(systemName: "wifi")
                                .font(.system(size: 17, weight: .medium))
                                .foregroundColor(.white)
                        )
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Wi-Fi соединение")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.white)
                        HStack(spacing: 6) {
                            Circle()
                                .fill(connectionDotColor)
                                .frame(width: 7, height: 7)
                            Text(appState.client.connectionState.title)
                                .font(.system(size: 12))
                                .foregroundColor(AppTheme.secondary)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppTheme.secondary)
                        .rotationEffect(.degrees(showConnectionDetails ? 90 : 0))
                }
                .padding(.horizontal, 14)
                .frame(height: 64)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showConnectionDetails {
                VStack(alignment: .leading, spacing: 8) {
                    infoLine("IP", appState.client.ipAddress.isEmpty ? "—" : appState.client.ipAddress)
                    infoLine("Модель", appState.selectedDevice?.model ?? "—")
                    Button {
                        Haptics.tap(enabled: appState.hapticsEnabled)
                        appState.client.reconnect()
                    } label: {
                        Text("Переподключить")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background(appState.accentColor.opacity(0.25))
                            .cornerRadius(10)
                    }
                    .buttonStyle(.plain)

                    if let mac = appState.selectedDevice?.wifiMac {
                        Button {
                            Haptics.tap(enabled: appState.hapticsEnabled)
                            WakeOnLAN.send(mac: mac, ip: appState.client.ipAddress)
                        } label: {
                            Text("Включить ТВ (Wake-on-LAN)")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(AppTheme.secondary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 36)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 14)
            }
        }
        .themedCard(accent: appState.accentColor)
    }

    private func infoLine(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.system(size: 13)).foregroundColor(AppTheme.secondary)
            Spacer()
            Text(value).font(.system(size: 13)).foregroundColor(.white)
        }
    }

    private var vibrationRow: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(AppTheme.cardRaised)
                .frame(width: 38, height: 38)
                .overlay(
                    Image(systemName: "gearshape")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundColor(.white)
                )
            Text("Вибрация")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.white)
            Spacer()
            Toggle("", isOn: $appState.hapticsEnabled)
                .labelsHidden()
                .tint(appState.accentColor)
        }
        .padding(.horizontal, 14)
        .frame(height: 60)
        .themedCard(accent: appState.accentColor)
    }

    private var aboutRow: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation { showAbout.toggle() }
            } label: {
                HStack(spacing: 12) {
                    Circle()
                        .fill(AppTheme.cardRaised)
                        .frame(width: 38, height: 38)
                        .overlay(
                            Image(systemName: "info.circle")
                                .font(.system(size: 17, weight: .medium))
                                .foregroundColor(.white)
                        )
                    Text("О приложении")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.white)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppTheme.secondary)
                }
                .padding(.horizontal, 14)
                .frame(height: 60)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showAbout {
                Text("WiFi Remote 1.0 — пульт для телевизоров Samsung Tizen (2016 и новее) по локальной сети Wi-Fi.")
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.secondary)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .themedCard(accent: appState.accentColor)
    }

    private var connectionDotColor: Color {
        switch appState.client.connectionState {
        case .connected: return AppTheme.online
        case .connecting, .waitingForApproval: return appState.accentColor
        case .failed, .disconnected: return AppTheme.offline
        }
    }

    private var disconnectButton: some View {
        Button {
            appState.closeRemote()
            appState.showSettings = false
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 17))
                Text("Отключиться")
                    .font(.system(size: 16, weight: .medium))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .themedCard(accent: appState.accentColor)
        }
        .buttonStyle(.plain)
        .padding(.top, 8)
    }
}
