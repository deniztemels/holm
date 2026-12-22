import SwiftUI

struct ControlGrid: View {
    var model: IslandModel

    var body: some View {
        Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            GridRow {
                ControlTile(
                    title: "Wi-Fi",
                    subtitle: model.isWiFiOn ? model.networkName : "Off",
                    symbol: model.isWiFiOn ? "wifi" : "wifi.slash",
                    tint: .blue,
                    isOn: model.isWiFiOn,
                    toggle: model.toggleWiFi,
                    action: { model.show(.wifi) }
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
                ControlTile(title: "8° Cloudy", subtitle: "H 11°  L 5°", symbol: "cloud.fill", tint: .cyan.opacity(0.45)) {
                    model.show(.weather)
                }
                ControlTile(title: "Output", subtitle: model.outputName, symbol: "headphones", tint: .white.opacity(0.22)) {
                    model.show(.sound)
                }
            }
        }
    }
}
