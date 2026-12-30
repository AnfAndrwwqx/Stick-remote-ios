import SwiftUI

struct TouchpadView: View {
    @EnvironmentObject var appState: AppState
    @State private var pointer = CGPoint(x: 0.5, y: 0.5)

    var body: some View {
        VStack(spacing: 0) {
            if !appState.touchpadFullscreen {
                header
            }
            Spacer(minLength: 8)
            pad
            Spacer(minLength: 10)
            if !appState.touchpadFullscreen {
                mouseButtons
                HomeIndicator()
            }
        }
    }

    private var header: some View {
        HStack {
            HeaderIconButton(systemImage: "chevron.left") {
                appState.activeTab = .remote
            }
            Spacer()
            Text("Тачпад")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
            Spacer()
            HeaderIconButton(systemImage: "arrow.up.left.and.arrow.down.right") {
                withAnimation {
                    appState.touchpadFullscreen = true
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
    }

    private var pad: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: 0x0E1424),
                                Color(hex: 0x0B111E),
                                Color(hex: 0x101A33)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(AppTheme.border, lineWidth: 1)
                    )
                    .overlay(alignment: .bottomTrailing) {
                        GlowingArc(accent: appState.accentColor)
                            .frame(width: size.width * 0.9, height: size.height * 0.9)
                            .opacity(0.65)
                    }
                    .clipped()

                Circle()
                    .stroke(appState.accentColor.opacity(0.85), lineWidth: 1.5)
                    .frame(width: 68, height: 68)
                    .shadow(color: appState.accentColor.opacity(0.35), radius: 12)
                    .position(
                        x: pointer.x * size.width,
                        y: pointer.y * size.height
                    )
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        pointer = CGPoint(
                            x: min(max(value.location.x / size.width, 0), 1),
                            y: min(max(value.location.y / size.height, 0), 1)
                        )
                    }
            )
        }
        .padding(.horizontal, 20)
        .frame(height: 400)
    }

    private var mouseButtons: some View {
        HStack(spacing: 0) {
            mouseButton(systemImage: "mouse") {
                Haptics.tap(enabled: appState.hapticsEnabled)
            }
            Rectangle()
                .fill(AppTheme.border)
                .frame(width: 1, height: 44)
            mouseButton(systemImage: "mouse.fill") {
                Haptics.tap(enabled: appState.hapticsEnabled)
            }
        }
        .themedCard(accent: appState.accentColor)
        .padding(.horizontal, 20)
        .padding(.bottom, 4)
    }

    private func mouseButton(systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 22, weight: .regular))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 66)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
