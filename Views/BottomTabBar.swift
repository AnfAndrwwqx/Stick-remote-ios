import SwiftUI

struct BottomTabBar: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppState.Tab.allCases, id: \.self) { tab in
                tabButton(tab)
            }
        }
        .themedCard(accent: appState.accentColor)
        .padding(.horizontal, 20)
        .padding(.bottom, 2)
    }

    private func tabButton(_ tab: AppState.Tab) -> some View {
        let active = appState.activeTab == tab
        return Button {
            Haptics.selection(enabled: appState.hapticsEnabled)
            appState.activeTab = tab
            if tab != .touchpad { appState.touchpadFullscreen = false }
        } label: {
            VStack(spacing: 5) {
                Image(systemName: icon(for: tab))
                    .font(.system(size: 19, weight: .medium))
                Text(title(for: tab))
                    .font(.system(size: 11, weight: active ? .medium : .regular))
                Rectangle()
                    .fill(active ? appState.accentColor : Color.clear)
                    .frame(width: 34, height: 2)
                    .cornerRadius(1)
            }
            .foregroundColor(active ? appState.accentColor : AppTheme.secondary)
            .frame(maxWidth: .infinity)
            .frame(height: 66)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func icon(for tab: AppState.Tab) -> String {
        switch tab {
        case .remote: return "rectangle.grid.1x2"
        case .touchpad: return "cursorarrow"
        case .keyboard: return "keyboard"
        }
    }

    private func title(for tab: AppState.Tab) -> String {
        switch tab {
        case .remote: return "Пульт"
        case .touchpad: return "Тачпад"
        case .keyboard: return "Клавиатура"
        }
    }
}
