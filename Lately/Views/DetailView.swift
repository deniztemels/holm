import SwiftUI

struct DetailView: View {
    var detail: IslandDetail
    var model: IslandModel

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Back", systemImage: "chevron.left", action: model.expand)
                    .labelStyle(.iconOnly)
                    .font(.islandTitle)
                    .frame(width: 26, height: 26)
                    .background(.controlFill(.control), in: .circle)
                    .buttonStyle(PressableButtonStyle())
                Spacer()
            }
            .overlay {
                Text(detail.title)
                    .font(.islandTitle)
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(height: 44)

            Group {
                switch detail {
                case .wifi: WiFiDetail(model: model)
                case .weather: WeatherDetail()
                case .sound: SoundDetail(model: model)
                case .system: SystemDetail()
                case .files: FilesDetail()
                }
            }
            .reveal(1)
        }
        .padding(.horizontal, 14)
    }
}
