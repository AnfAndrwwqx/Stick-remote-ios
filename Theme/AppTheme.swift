import SwiftUI
import UIKit

enum AccentColorOption: String, CaseIterable, Identifiable {
    case blue
    case purple
    case pink
    case red
    case orange
    case green

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .blue:   return Color(hex: 0x0A84FF)
        case .purple: return Color(hex: 0x8B3DF5)
        case .pink:   return Color(hex: 0xD135B8)
        case .red:    return Color(hex: 0xFF3B4E)
        case .orange: return Color(hex: 0xE8823A)
        case .green:  return Color(hex: 0x12B978)
        }
    }

    var title: String {
        switch self {
        case .blue:   return "Синий"
        case .purple: return "Фиолетовый"
        case .pink:   return "Розовый"
        case .red:    return "Красный"
        case .orange: return "Оранжевый"
        case .green:  return "Зелёный"
        }
    }
}

enum AppTheme {
    static let background = Color(hex: 0x05070D)
    static let card = Color(hex: 0x11141F)
    static let cardRaised = Color(hex: 0x171B29)
    static let key = Color(hex: 0x171B29)
    static let border = Color(hex: 0x23283A)
    static let text = Color.white
    static let secondary = Color(hex: 0x8E95AE)
    static let online = Color(hex: 0x12D64A)
    static let offline = Color(hex: 0xFF6B6B)
    static let warning = Color(hex: 0xFFB340)
    static let cornerRadius: CGFloat = 18
}

extension Color {
    init(hex: UInt) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / CGFloat(255),
            green: CGFloat((hex >> 8) & 0xFF) / CGFloat(255),
            blue: CGFloat(hex & 0xFF) / CGFloat(255)
        )
    }
}

struct ThemedCardModifier: ViewModifier {
    var highlighted: Bool
    var accent: Color

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadius, style: .continuous)
                    .fill(AppTheme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.cornerRadius, style: .continuous)
                            .stroke(highlighted ? accent.opacity(0.9) : AppTheme.border,
                                    lineWidth: highlighted ? 1.5 : 1)
                    )
                    .shadow(color: highlighted ? accent.opacity(0.22) : .clear,
                            radius: highlighted ? 16 : 0)
            )
    }
}

struct RemoteKeyModifier: ViewModifier {
    var accent: Color
    var isActive: Bool

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.cardRaised, AppTheme.card],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 34, style: .continuous)
                            .stroke(isActive ? accent.opacity(0.6) : AppTheme.border, lineWidth: 1)
                    )
                    .shadow(color: isActive ? accent.opacity(0.25) : .clear, radius: 12)
            )
    }
}

extension View {
    func themedCard(highlighted: Bool = false, accent: Color = AccentColorOption.blue.color) -> some View {
        modifier(ThemedCardModifier(highlighted: highlighted, accent: accent))
    }

    func remoteKeyStyle(accent: Color = AccentColorOption.blue.color, isActive: Bool = false) -> some View {
        modifier(RemoteKeyModifier(accent: accent, isActive: isActive))
    }
}

enum Haptics {
    static func tap(enabled: Bool) {
        guard enabled else { return }
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    static func selection(enabled: Bool) {
        guard enabled else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
