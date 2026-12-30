import SwiftUI

/// Светящаяся дуга в левом верхнем углу экрана выбора устройства.
struct GlowingArc: View {
    var accent: Color

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            Path { path in
                path.addArc(
                    withCenter: CGPoint(x: w * 1.02, y: h * 0.50),
                    radius: w * 1.15,
                    startAngle: .degrees(194),
                    endAngle: .degrees(266),
                    clockwise: false
                )
            }
            .stroke(
                LinearGradient(
                    colors: [accent.opacity(0.85), accent.opacity(0.45), accent.opacity(0.0)],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                lineWidth: 1.6
            )
            .shadow(color: accent.opacity(0.55), radius: 16)
        }
        .allowsHitTesting(false)
    }
}

struct HomeIndicator: View {
    var body: some View {
        Capsule()
            .fill(Color.white.opacity(0.85))
            .frame(width: 134, height: 5)
            .padding(.bottom, 8)
    }
}

struct HeaderIconButton: View {
    let systemImage: String
    var accent: Color = .white
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(accent)
                .frame(width: 38, height: 38)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
