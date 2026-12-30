import SwiftUI

struct AddDeviceView: View {
    @EnvironmentObject var appState: AppState
    @State private var ipInput = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                HeaderIconButton(systemImage: "chevron.left") {
                    appState.showAddDevice = false
                }
                Spacer()
                Text("Добавить устройство")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                Color.clear.frame(width: 38, height: 38)
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Найденные телевизоры")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(AppTheme.secondary)
                        Text("Поиск устройств в локальной сети…")
                            .font(.system(size: 14))
                            .foregroundColor(AppTheme.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .themedCard(accent: appState.accentColor)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Ввести IP вручную")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(AppTheme.secondary)
                        HStack(spacing: 10) {
                            TextField("192.168.1.42", text: $ipInput)
                                .keyboardType(.decimalPad)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .font(.system(size: 16))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .frame(height: 50)
                                .background(AppTheme.cardRaised)
                                .cornerRadius(12)
                            Button {
                                appState.showAddDevice = false
                            } label: {
                                Text("Подключить")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14)
                                    .frame(height: 50)
                                    .background(appState.accentColor)
                                    .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
            HomeIndicator()
        }
    }
}
