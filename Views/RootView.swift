import SwiftUI

struct RootView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            if appState.selectedDevice != nil {
                VStack(spacing: 0) {
                    if appState.touchpadFullscreen && appState.activeTab == .touchpad {
                        TouchpadView()
                    } else {
                        currentTabView
                        BottomTabBar()
                    }
                }
            } else {
                DeviceListView()
            }
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: $appState.showSettings) {
            SettingsView().environmentObject(appState)
        }
        .fullScreenCover(isPresented: $appState.showAddDevice) {
            AddDeviceView().environmentObject(appState)
        }
    }

    @ViewBuilder
    private var currentTabView: some View {
        switch appState.activeTab {
        case .remote:
            RemoteView()
        case .touchpad:
            TouchpadView()
        case .keyboard:
            KeyboardView()
        }
    }
}
