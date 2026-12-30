import SwiftUI

struct RemoteView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    statusCard
                    Spacer(minLength: 8)
                    dpad
                    Spacer(minLength: 8)
                    bottomRows
                }
            }
            HomeIndicator()
        }
    }

    private var header: some View {
        HStack {
            HeaderIconButton(systemImage: "chevron.left") {
                appState.closeRemote()
            }
            Spacer()
            Button {
                send(.power)
            } label: {
                Image(systemName: "power")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 46, height: 46)
                    .background(
                        Circle()
                            .fill(AppTheme.cardRaised)
                            .overlay(Circle().stroke(appState.accentColor.opacity(0.45), lineWidth: 1))
                            .shadow(color: appState.accentColor.opacity(0.3), radius: 12)
                    )
            }
            .buttonStyle(.plain)
            Spacer()
            HeaderIconButton(systemImage: "gearshape") {
                appState.showSettings = true
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
    }

    private var statusCard: some View {
        let state = appState.client.connectionState
        return VStack(spacing: 10) {
            HStack(spacing: 12) {
                Circle()
                    .fill(statusDotColor(state))
                    .frame(width: 10, height: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(state.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.white)
                    Text(appState.client.name)
                        .font(.system(size: 13))
                        .foregroundColor(AppTheme.secondary)
                }
                Spacer()
                Image(systemName: "tv")
                    .font(.system(size: 24, weight: .regular))
                    .foregroundColor(appState.accentColor)
            }
            .padding(.horizontal, 16)
            .frame(height: 66)
            .themedCard(accent: appState.accentColor)

            if let detail = state.detail {
                VStack(spacing: 8) {
                    Text(detail)
                        .font(.system(size: 13))
                        .foregroundColor(AppTheme.secondary)
                        .multilineTextAlignment(.center)
                    if appState.client.certificateMismatch {
                        Button {
                            appState.client.acceptNewCertificate()
                        } label: {
                            Text("Принять новый сертификат")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(appState.accentColor)
                                .cornerRadius(9)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .themedCard(accent: appState.accentColor)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    private var dpad: some View {
        ZStack {
            arrowPetal(systemImage: "chevron.up", key: .up, size: CGSize(width: 82, height: 78))
                .offset(y: -82)
            arrowPetal(systemImage: "chevron.left", key: .left, size: CGSize(width: 82, height: 82))
                .offset(x: -86)
            arrowPetal(systemImage: "chevron.right", key: .right, size: CGSize(width: 82, height: 82))
                .offset(x: 86)
            arrowPetal(systemImage: "chevron.down", key: .down, size: CGSize(width: 82, height: 78))
                .offset(y: 82)

            Button {
                send(.enter)
            } label: {
                Text("OK")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 98, height: 98)
                    .background(
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [AppTheme.cardRaised, AppTheme.card],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(Circle().stroke(AppTheme.border, lineWidth: 1))
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(height: 266)
    }

    private func arrowPetal(systemImage: String, key: TVKey, size: CGSize) -> some View {
        HoldButton(
            onPress: {
                Haptics.tap(enabled: appState.hapticsEnabled)
                appState.client.sendKey(key, action: .press)
            },
            onRepeat: {
                appState.client.sendKey(key, action: .click)
            },
            onRelease: {
                appState.client.sendKey(key, action: .release)
            }
        ) {
            Image(systemName: systemImage)
                .font(.system(size: 24, weight: .medium))
                .foregroundColor(.white)
                .frame(width: size.width, height: size.height)
                .remoteKeyStyle(accent: appState.accentColor)
        }
    }

    private var bottomRows: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                smallKey(systemImage: "arrow.uturn.left", key: .back)
                smallKey(systemImage: "house", key: .home)
                smallKey(systemImage: "line.horizontal.3", key: .menu)
            }
            HStack(spacing: 12) {
                volumeCapsule
                channelCapsule
            }
        }
        .padding(.horizontal, 20)
    }

    private func smallKey(systemImage: String, key: TVKey) -> some View {
        Button {
            send(key)
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 21, weight: .regular))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 60)
                .remoteKeyStyle(accent: appState.accentColor)
        }
        .buttonStyle(.plain)
    }

    private var volumeCapsule: some View {
        HStack(spacing: 0) {
            holdCapsuleItem(systemImage: "minus", key: .volumeDown)
            Button { send(.mute) } label: {
                Image(systemName: "speaker.wave.2")
                    .font(.system(size: 18))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 60)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            holdCapsuleItem(systemImage: "plus", key: .volumeUp)
        }
        .frame(height: 60)
        .remoteKeyStyle(accent: appState.accentColor)
    }

    private var channelCapsule: some View {
        HStack(spacing: 0) {
            holdCapsuleItem(systemImage: "minus", key: .channelDown)
            Button { send(.channelList) } label: {
                Image(systemName: "tv")
                    .font(.system(size: 18))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 60)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            holdCapsuleItem(systemImage: "plus", key: .channelUp)
        }
        .frame(height: 60)
        .remoteKeyStyle(accent: appState.accentColor)
    }

    private func holdCapsuleItem(systemImage: String, key: TVKey) -> some View {
        HoldButton(
            onPress: {
                Haptics.tap(enabled: appState.hapticsEnabled)
                appState.client.sendKey(key, action: .press)
            },
            onRepeat: {
                appState.client.sendKey(key, action: .click)
            },
            onRelease: {
                appState.client.sendKey(key, action: .release)
            }
        ) {
            Image(systemName: systemImage)
                .font(.system(size: 18, weight: .regular))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 60)
        }
    }

    private func send(_ key: TVKey) {
        Haptics.tap(enabled: appState.hapticsEnabled)
        appState.client.sendKey(key, action: .click)
    }

    private func statusDotColor(_ state: ConnectionState) -> Color {
        switch state {
        case .connected: return AppTheme.online
        case .connecting, .waitingForApproval: return appState.accentColor
        case .failed, .disconnected: return AppTheme.offline
        }
    }
}
