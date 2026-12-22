import SwiftUI

struct DetailView: View {
    var detail: IslandDetail
    var model: IslandModel

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Back", systemImage: "chevron.left", action: model.expand)
                    .labelStyle(.iconOnly)
                    .font(.headline)
                    .frame(width: 30, height: 30)
                    .background(.white.opacity(0.14), in: .circle)
                    .buttonStyle(PressableButtonStyle())
                Spacer()
            }
            .overlay {
                Text(detail.title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(height: 62)

            switch detail {
            case .wifi: WiFiDetail(model: model)
            case .weather: WeatherDetail()
            case .sound: SoundDetail(model: model)
            case .system: SystemDetail()
            case .files: FilesDetail()
            }
        }
        .padding(.horizontal, 18)
    }
}
