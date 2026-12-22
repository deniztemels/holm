import SwiftUI

struct QuickActions: View {
    var model: IslandModel

    var body: some View {
        HStack(spacing: 8) {
            CircleButton(title: "Wi-Fi", symbol: model.isWiFiOn ? "wifi" : "wifi.slash", isOn: model.isWiFiOn) {
                model.show(.wifi)
            }
            CircleButton(title: "Focus", symbol: model.isFocusOn ? "book.fill" : "moon.fill", isOn: model.isFocusOn, action: model.toggleFocus)
            CircleButton(title: "Sound output", symbol: "headphones") { model.show(.sound) }
            CircleButton(title: "Weather", symbol: "cloud.fill") { model.show(.weather) }
            CircleButton(title: "Recent files", symbol: "tray.full.fill") { model.show(.files) }
        }
    }
}
