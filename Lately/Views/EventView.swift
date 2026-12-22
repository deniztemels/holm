import SwiftUI

struct EventView: View {
    var event: IslandEvent
    var model: IslandModel

    var body: some View {
        Button(action: open) {
            Group {
                switch event {
                case .trackChanged:
                    EventRow(title: model.track.title, subtitle: model.track.artist) {
                        ArtworkView(track: model.track, cornerRadius: 9)
                    } trailing: {
                        WaveformView(colors: [.white, .white], isPlaying: model.isPlaying)
                            .frame(width: 18, height: 14)
                    }
                case .fileDownloaded:
                    EventRow(title: "Lecture Notes.pdf", subtitle: "Downloaded") {
                        IconBadge(symbol: "doc.fill", color: .red)
                    } trailing: {
                        Image(systemName: "checkmark")
                            .font(.islandTitle)
                    }
                case .processorBusy:
                    EventRow(title: "Processor is busy", subtitle: "Simulator") {
                        IconBadge(symbol: "cpu.fill", color: .orange)
                    } trailing: {
                        Text(0.94, format: .percent)
                            .font(.islandTitle)
                            .monospacedDigit()
                    }
                case .volumeChanged:
                    VolumeEventView(volume: model.volume)
                case .focusEnabled:
                    FocusEventView()
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func open() { model.open(event) }
}
