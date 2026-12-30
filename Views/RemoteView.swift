import SwiftUI

struct RemoteView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            header
            statusCard
            Spacer(minLength: 8)
            dpad
            Spacer(minLength: 8)
            bottomRows
            Spacer(minLength: 8)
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
                Haptics.tap(enabled: appState.hapticsEnabled)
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
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.secondary)
                    .multilineTextAlignment(.center)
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
            dpadPetal(systemImage: "chevron.up", size: CGSize(width: 82, height: 78))
                .offset(y: -82)
            dpadPetal(systemImage: "chevron.left", size: CGSize(width: 82, height: 82))
                .offset(x: -86)
            dpadPetal(systemImage: "chevron.right", size: CGSize(width: 82, height: 82))
                .offset(x: 86)
            dpadPetal(systemImage: "chevron.down", size: CGSize(width: 82, height: 78))
                .offset(y: 82)

            Button {
                Haptics.tap(enabled: appState.hapticsEnabled)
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
                            .overlay(
                                Circle().stroke(AppTheme.border, lineWidth: 1)
                            )
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(height: 266)
    }

    private func dpadPetal(systemImage: String, size: CGSize) -> some View {
        Button {
            Haptics.tap(enabled: appState.hapticsEnabled)
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 24, weight: .medium))
                .foregroundColor(.white)
                .frame(width: size.width, height: size.height)
                .remoteKeyStyle(accent: appState.accentColor)
        }
        .buttonStyle(.plain)
    }

    private var bottomRows: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                smallKey(systemImage: "arrow.uturn.left")
                smallKey(systemImage: "house")
                smallKey(systemImage: "line.horizontal.3")
            }
            HStack(spacing: 12) {
                capsule(symbols: ["minus", "speaker.wave.2", "plus"])
                capsule(symbols: ["minus", "tv", "plus"])
            }
        }
        .padding(.horizontal, 20)
    }

    private func smallKey(systemImage: String) -> some View {
        Button {
            Haptics.tap(enabled: appState.hapticsEnabled)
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

    private func capsule(symbols: [String]) -> some View {
        Button {
            Haptics.tap(enabled: appState.hapticsEnabled)
        } label: {
            HStack(spacing: 0) {
                ForEach(symbols, id: \.self) { symbol in
                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .regular))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 60)
            .remoteKeyStyle(accent: appState.accentColor)
        }
        .buttonStyle(.plain)
    }

    private func statusDotColor(_ state: ConnectionState) -> Color {
        switch state {
        case .connected: return AppTheme.online
        case .connecting, .waitingForApproval: return appState.accentColor
        case .failed, .disconnected: return AppTheme.offline
        }
    }
}
