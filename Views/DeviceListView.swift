import SwiftUI
import Combine

struct DeviceListView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        ZStack(alignment: .top) {
            AppTheme.background.ignoresSafeArea()

            GlowingArc(accent: appState.accentColor)
                .frame(height: 320)

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    HeaderIconButton(systemImage: "gearshape", accent: .white) {
                        appState.showSettings = true
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)

                VStack(spacing: 6) {
                    Image(systemName: "wifi")
                        .font(.system(size: 56, weight: .bold))
                        .foregroundColor(appState.accentColor)
                        .shadow(color: appState.accentColor.opacity(0.5), radius: 18)

                    Text("WiFi Remote")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(.white)

                    Text("Выберите устройство")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundColor(AppTheme.secondary)
                }
                .padding(.top, 22)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        ForEach(appState.devices) { device in
                            deviceRow(device)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        removeDevice(device)
                                    } label: {
                                        Label("Удалить", systemImage: "trash")
                                    }
                                }
                        }

                        Button {
                            appState.showAddDevice = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "plus")
                                    .font(.system(size: 20, weight: .medium))
                                    .foregroundColor(.white)
                                Text("Добавить устройство")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 62)
                            .themedCard(accent: appState.accentColor)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 34)
                    .padding(.bottom, 20)
                }
                .padding(.top, 4)

                HomeIndicator()
            }
        }
        .task {
            await refreshStatuses()
            for await _ in Timer.publish(every: 5, on: .main, in: .common).autoconnect().values {
                await refreshStatuses()
            }
        }
    }

    @MainActor
    private func refreshStatuses() async {
        let snapshot = appState.devices
        let results = await withTaskGroup(of: (String, Bool).self) { group in
            for device in snapshot {
                group.addTask {
                    let found = await TVDiscovery.probe(ip: device.ipAddress)
                    return (device.id, found != nil)
                }
            }
            var output: [(String, Bool)] = []
            for await item in group { output.append(item) }
            return output
        }
        for (id, online) in results {
            appState.updateOnlineStatus(deviceID: id, isOnline: online)
        }
    }

    private func deviceRow(_ device: TVDevice) -> some View {
        let isSelected = appState.lastDeviceID == device.id
        return Button {
            appState.selectDevice(device)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "tv")
                    .font(.system(size: 26, weight: .regular))
                    .foregroundColor(appState.accentColor)
                    .frame(width: 42)

                VStack(alignment: .leading, spacing: 4) {
                    Text(device.name)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(device.isOnline ? AppTheme.online : AppTheme.secondary)
                            .frame(width: 7, height: 7)
                        Text(device.isOnline ? "Онлайн" : "Не в сети")
                            .font(.system(size: 12))
                            .foregroundColor(AppTheme.secondary)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(appState.accentColor)
            }
            .padding(.horizontal, 16)
            .frame(height: 72)
            .themedCard(highlighted: isSelected, accent: appState.accentColor)
        }
        .buttonStyle(.plain)
    }

    private func removeDevice(_ device: TVDevice) {
        appState.removeDevice(device)
    }
}
