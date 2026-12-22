import SwiftUI

struct ExpandedView: View {
    @Bindable var model: IslandModel

    var body: some View {
        VStack(spacing: 14) {
            NowPlayingRow(model: model)
                .reveal(0)
            HStack(spacing: 10) {
                LevelSlider(title: "Volume", symbol: "speaker.wave.3.fill", value: $model.volume)
                LevelSlider(title: "Brightness", symbol: "sun.max.fill", value: $model.brightness)
            }
            .reveal(1)
            HStack(spacing: 0) {
                QuickActions(model: model)
                Spacer()
                MetricsButton(model: model)
            }
            .reveal(2)
        }
        .padding(.horizontal, 20)
    }
}
