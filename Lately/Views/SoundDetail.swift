import SwiftUI

struct SoundDetail: View {
    @Bindable var model: IslandModel

    var body: some View {
        VStack(spacing: 4) {
            LevelSlider(title: "Volume", symbol: "speaker.wave.3.fill", value: $model.volume)
                .padding(.bottom, 12)
            ForEach(MockData.outputs) { output in
                Button {
                    model.selectOutput(output.title)
                } label: {
                    DetailRow(item: output, isSelected: model.outputName == output.title)
                }
                .buttonStyle(PressableButtonStyle())
            }
        }
    }
}
