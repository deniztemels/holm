import SwiftUI

/// The player of the Now page. Leaves room for the cover, which travels above all states.
struct PlayerSection: View {
    /// Between the cover and the title.
    private static let gap = 16.0

    var model: IslandModel

    var body: some View {
        let music = model.music
        if let state = music.state {
            VStack(spacing: 10) {
                HStack(spacing: Self.gap) {
                    Button {
                        music.openPlayer()
                        model.close()
                    } label: {
                        Color.clear
                            .frame(width: IslandLayout.openCover, height: IslandLayout.openCover)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .onGeometryChange(for: Double.self) { $0.frame(in: .named(OpenView.space)).minY } action: { top in
                        Task { model.coverMoved(to: top) }
                    }
                    .help("Show \(music.playerName)")
                    .keyboardReachable(in: .rect(cornerRadius: 20), action: music.openPlayer)
                    .accessibilityLabel("Show \(music.playerName)")
                    VStack(alignment: .leading, spacing: 2) {
                        ScrollingText(text: state.title)
                            .font(.islandHeadline)
                        ScrollingText(text: state.artist.isEmpty ? music.playerName : state.artist)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Color.islandSecondary)
                    }
                    .lineLimit(1)
                    .id(state.title + state.artist)
                    .transition(.blurReplace)
                    .modifier(ClearOfCover(
                        model: model, leading: IslandLayout.openPadding + IslandLayout.openCover + Self.gap - IslandLayout.openWidth / 2,
                        trailing: IslandLayout.openWidth / 2, distance: Self.gap, fullWidth: IslandLayout.openWidth
                    ))
                    .accessibilityElement(children: .combine)
                    WaveformView(isPlaying: state.isPlaying, color: music.tint)
                        .frame(width: 28, height: 18)
                }
                .readableOnGlass()
                if music.isBlocked, state.player != nil {
                    Text("To control music, allow Lately in System Settings › Privacy & Security › Automation.")
                        .font(.islandDetail)
                        .foregroundStyle(Color.islandSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .readableOnGlass()
                }
                if let progress = music.progress {
                    TrackBar(progress: progress, seek: music.seek)
                        .allowsHitTesting(state.canSeek)
                        .readableOnGlass()
                }
                HStack(spacing: 34) {
                    GlyphButton(title: "Previous", symbol: "backward.fill", glyph: 25, size: 48) { music.send(.previous) }
                        .modifier(Unavailable(isActive: !state.canSkip))
                    GlyphButton(title: state.isPlaying ? "Pause" : "Play", symbol: state.isPlaying ? "pause.fill" : "play.fill", glyph: 34, size: 56) {
                        music.send(.toggle)
                    }
                    GlyphButton(title: "Next", symbol: "forward.fill", glyph: 25, size: 48) { music.send(.next) }
                        .modifier(Unavailable(isActive: !state.canSkip))
                }
                .frame(maxWidth: .infinity)
                .overlay(alignment: .trailing) {
                    let output = model.audio.outputs.first { $0.id == model.audio.current }
                    GlyphButton(title: "Sound", symbol: output?.symbol ?? "speaker.wave.2.fill", glyph: 16, size: 36) { model.open(.controls) }
                        // A pale symbol disappears over a white window.
                        .smoked(in: .circle)
                }
                .readableOnGlass()
            }
            .animation(IslandMotion.contentIn, value: state.title + state.artist)
        }
    }
}

/// Most videos have nothing before or after them.
private struct Unavailable: ViewModifier {
    var isActive: Bool

    func body(content: Content) -> some View {
        content
            .disabled(isActive)
            .opacity(isActive ? 0.35 : 1)
    }
}
