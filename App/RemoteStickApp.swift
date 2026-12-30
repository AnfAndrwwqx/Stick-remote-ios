import SwiftUI

@main
struct RemoteStickApp: App {
    var body: some Scene {
        WindowGroup {
            Text("WiFi Remote")
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(red: 5 / 255, green: 7 / 255, blue: 13 / 255).ignoresSafeArea())
        }
    }
}
