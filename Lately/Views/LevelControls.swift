import SwiftUI

struct LevelControls: View {
    @Bindable var model: IslandModel

    var body: some View {
        HStack(spacing: 10) {
            LevelSlider(title: "Volume", symbol: "speaker.wave.3.fill", value: $model.volume)
            LevelSlider(title: "Brightness", symbol: "sun.max.fill", value: $model.brightness)
        }
    }
}
