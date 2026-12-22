import SwiftUI

struct ToolsScreen: View {
    var model: IslandModel

    var body: some View {
        HStack(spacing: 10) {
            QuickButton(title: "Timer", symbol: "timer") { model.open(.timer) }
            QuickButton(title: "Sound", symbol: "speaker.wave.2.fill") { model.open(.sound) }
            QuickButton(title: "System", symbol: "gauge.with.dots.needle.50percent") { model.open(.system) }
            QuickButton(title: "Settings", symbol: "gearshape.fill", action: model.openSettings)
        }
    }
}
