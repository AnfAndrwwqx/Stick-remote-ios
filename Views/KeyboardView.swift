import SwiftUI

struct KeyboardView: View {
    @EnvironmentObject var appState: AppState
    @State private var text = ""
    @State private var isShifted = false
    @State private var isEnglish = false
    @State private var showNumbers = false
    @State private var longPressedKey: String?
    @State private var debounceTask: Task<Void, Never>?

    private let ruRows = [
        ["Й", "Ц", "У", "К", "Е", "Н", "Г", "Ш", "Щ", "З", "Х"],
        ["Ф", "Ы", "В", "А", "П", "Р", "О", "Л", "Д", "Ж", "Э"],
        ["Я", "Ч", "С", "М", "И", "Т", "Ь", "Б", "Ю"]
    ]
    private let enRows = [
        ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"],
        ["A", "S", "D", "F", "G", "H", "J", "K", "L"],
        ["Z", "X", "C", "V", "B", "N", "M"]
    ]
    private let numberRows = [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["-", ":", ";", "(", ")", "/", "&", "@", "\"", "'"],
        ["#", "%", "+", "=", "?", "!", "*", ","]
    ]

    var body: some View {
        VStack(spacing: 0) {
            header
            textField
            Spacer(minLength: 8)
            keyboard
            Spacer(minLength: 8)
            HomeIndicator()
        }
        .onDisappear {
            debounceTask?.cancel()
        }
    }

    private var header: some View {
        HStack {
            HeaderIconButton(systemImage: "chevron.left") {
                appState.activeTab = .remote
            }
            Spacer()
            Text("Клавиатура")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
            Spacer()
            HeaderIconButton(systemImage: "xmark") {
                appState.activeTab = .remote
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
    }

    private var textField: some View {
        HStack(spacing: 8) {
            Text(text.isEmpty ? "Введите текст…" : text)
                .font(.system(size: 16))
                .foregroundColor(text.isEmpty ? AppTheme.secondary : .white)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            if !text.isEmpty {
                Button {
                    debounceTask?.cancel()
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(AppTheme.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .themedCard(accent: appState.accentColor)
        .padding(.horizontal, 20)
        .padding(.top, 14)
    }

    private var keyboard: some View {
        let rows = showNumbers ? numberRows : (isEnglish ? enRows : ruRows)
        return VStack(spacing: 8) {
            ForEach(rows.indices, id: \.self) { rowIndex in
                HStack(spacing: 5) {
                    if rowIndex == 2 {
                        keyButton(label: "shift", systemImage: "arrow.up", width: 40, isHighlighted: isShifted) {
                            isShifted.toggle()
                        }
                    }
                    ForEach(rows[rowIndex], id: \.self) { char in
                        letterKey(char)
                    }
                    if rowIndex == 2 {
                        keyButton(label: "backspace", systemImage: "delete.left", width: 40) {
                            guard !text.isEmpty else { return }
                            text.removeLast()
                            scheduleTextSend()
                        }
                    }
                }
            }
            HStack(spacing: 8) {
                keyButton(label: "123", width: 52) {
                    showNumbers.toggle()
                }
                keyButton(label: "globe", systemImage: "globe", width: 50) {
                    showNumbers = false
                    isEnglish.toggle()
                }
                keyButton(label: "space", text: "Пробел") {
                    insert(" ")
                }
                Button {
                    Haptics.tap(enabled: appState.hapticsEnabled)
                    sendAndFinish()
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white)
                        .frame(width: 56, height: 48)
                        .background(appState.accentColor)
                        .cornerRadius(10)
                        .shadow(color: appState.accentColor.opacity(0.45), radius: 10)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
    }

    private func letterKey(_ char: String) -> some View {
        let display = showNumbers ? char : (isShifted ? char.uppercased() : char.lowercased())
        let alternate: String? = char == "Е" ? "Ё" : (char == "Ь" ? "Ъ" : nil)
        return Button {
            if longPressedKey == char {
                longPressedKey = nil
                return
            }
            insert(display)
            if isShifted { isShifted = false }
        } label: {
            Text(display)
                .font(.system(size: 17, weight: .regular))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(AppTheme.key)
                .cornerRadius(8)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.4)
                .onEnded { _ in
                    if let alternate = alternate {
                        longPressedKey = char
                        Haptics.tap(enabled: appState.hapticsEnabled)
                        insert(alternate)
                    }
                }
        )
    }

    private func keyButton(
        label: String,
        systemImage: String? = nil,
        text: String? = nil,
        width: CGFloat? = nil,
        isHighlighted: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            Haptics.tap(enabled: appState.hapticsEnabled)
            action()
        } label: {
            Group {
                if let systemImage = systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white)
                } else {
                    Text(text ?? label)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white)
                }
            }
            .frame(width: width, height: 48)
            .frame(maxWidth: width == nil ? CGFloat.infinity : nil)
            .background(isHighlighted ? appState.accentColor.opacity(0.35) : AppTheme.key)
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }

    private func insert(_ char: String) {
        Haptics.tap(enabled: appState.hapticsEnabled)
        text.append(char)
        scheduleTextSend()
    }

    /// Текст уходит на ТВ по мере набора с задержкой 150 мс.
    private func scheduleTextSend() {
        debounceTask?.cancel()
        debounceTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 150_000_000)
            guard !Task.isCancelled else { return }
            appState.client.sendText(text)
        }
    }

    private func sendAndFinish() {
        debounceTask?.cancel()
        appState.client.sendText(text)
        appState.client.sendTextEnd()
        text = ""
    }
}
