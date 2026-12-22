import SwiftUI

/// The player of the Now page. Leaves room for the cover, which travels above all states.
struct PlayerSection: View {
    var model: IslandModel
    /// On the black part. Further down the player needs a card like everything else.
    var isFirst = true

    var body: some View {
        let music = model.music
        if let state = music.state {
            VStack(spacing: 10) {
                HStack(spacing: 16) {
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
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Color.islandSecondary)
                    }
                    .lineLimit(1)
                    .id(state.title + state.artist)
                    .transition(.blurReplace)
                    .accessibilityElement(children: .combine)
                    WaveformView(isPlaying: state.isPlaying, color: music.tint)
                        .frame(width: 28, height: 18)
                }
                if music.isBlocked, state.player != nil {
                    Text("To control music, allow Lately in System Settings › Privacy & Security › Automation.")
                        .font(.islandDetail)
                        .foregroundStyle(Color.islandSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if let progress = music.progress {
                    TrackBar(progress: progress, seek: music.seek)
                        .allowsHitTesting(state.canSeek)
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
            }
            // Together with the padding of the page this puts the cover where the island expects it.
            .padding(IslandLayout.coverInset - IslandLayout.openPadding)
            .background { if isFirst { coverLight } else { pane } }
            .animation(IslandMotion.contentIn, value: state.title + state.artist)
        }
    }
}

private extension PlayerSection {
    /// The cover throws a little of its color on the black around it.
    @ViewBuilder var coverLight: some View {
        if let tint = model.music.tint {
            RadialGradient(
                colors: [Color(nsColor: tint).opacity(0.3), Color(nsColor: tint).opacity(0.08), .clear],
                center: UnitPoint(x: 0.24, y: 0.34), startRadius: 0, endRadius: 250
            )
            // Reaches past the island on all sides and fades before its own end, so no edge of it ever shows.
            .mask { LinearGradient(stops: [.init(color: .black, location: 0.45), .init(color: .clear, location: 0.95)], startPoint: .top, endPoint: .bottom) }
            .padding(.horizontal, -70)
            .padding(.top, -40)
            .padding(.bottom, -10)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .transition(.opacity)
            .animation(.easeInOut(duration: 0.8), value: tint)
        }
    }

    var pane: some View {
        RoundedRectangle(cornerRadius: Card.radius, style: .continuous).fill(Color(white: 0.13).opacity(0.8))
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
