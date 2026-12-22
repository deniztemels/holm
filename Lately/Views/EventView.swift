import SwiftUI

struct EventView: View {
    var event: IslandEvent
    var model: IslandModel
    var namespace: Namespace.ID

    var body: some View {
        Button(action: open) {
            Group {
                switch event {
                case .trackChanged:
                    EventRow(title: model.track.title, subtitle: model.track.artist) {
                        ArtworkView(track: model.track, cornerRadius: 10)
                            .matchedGeometryEffect(id: "artwork", in: namespace)
                    } trailing: {
                        WaveformView(colors: model.track.colors, isPlaying: model.isPlaying)
                            .frame(width: 26, height: 20)
                    }
                case .fileDownloaded:
                    EventRow(title: "Lecture Notes.pdf", subtitle: "Downloaded, 2.4 MB") {
                        EventSymbol(name: "doc.richtext.fill", color: .red)
                    } trailing: {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.green)
                    }
                case .processorBusy:
                    EventRow(title: "Processor is busy", subtitle: "Simulator, high for 10 minutes") {
                        EventSymbol(name: "cpu.fill", color: .orange)
                    } trailing: {
                        Text(0.94, format: .percent)
                            .font(.title3)
                            .monospacedDigit()
                            .foregroundStyle(.orange)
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
