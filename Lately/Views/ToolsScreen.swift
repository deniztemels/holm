import SwiftUI

struct ToolsScreen: View {
    var model: IslandModel

    var body: some View {
        HStack(spacing: 10) {
            QuickButton(title: "Sound", symbol: "speaker.wave.2.fill", color: .islandSound) { model.open(.sound) }
            QuickButton(title: "System", symbol: "gauge.with.dots.needle.50percent", color: .islandBreak) { model.open(.system) }
            QuickButton(title: "Settings", symbol: "gearshape.fill", color: .init(white: 0.8), action: model.openSettings)
        }
    }
}
