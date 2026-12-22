import SwiftUI

struct ControlGrid: View {
    var model: IslandModel

    var body: some View {
        Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            GridRow {
                ControlTile(
                    title: "Wi-Fi",
                    subtitle: model.isWiFiOn ? "Home" : "Off",
                    symbol: model.isWiFiOn ? "wifi" : "wifi.slash",
                    tint: .blue,
                    isOn: model.isWiFiOn,
                    action: model.toggleWiFi
                )
                ControlTile(
                    title: "Focus",
                    subtitle: model.isFocusOn ? "Study" : "Off",
                    symbol: model.isFocusOn ? "book.fill" : "moon.fill",
                    tint: .indigo,
                    isOn: model.isFocusOn,
                    action: model.toggleFocus
                )
            }
            GridRow {
                ControlTile(title: "8° Cloudy", subtitle: "H 11°  L 5°", symbol: "cloud.fill", tint: .cyan.opacity(0.45), action: {})
                ControlTile(title: "Output", subtitle: "Headphones", symbol: "headphones", tint: .white.opacity(0.22), action: {})
            }
        }
    }
}
