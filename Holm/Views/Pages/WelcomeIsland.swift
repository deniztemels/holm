import SwiftUI

/// A small island that shows what the real one will do: a timer, music, a call for attention.
struct WelcomeIsland: View {
    private enum Face: CaseIterable { case timer, music, done }

    @State private var face = Face.timer

    var body: some View {
        ZStack {
            Capsule()
                .fill(.black)
                .overlay { Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1) }
                .frame(width: width, height: face == .done ? 52 : 40)
                .shadow(color: color.opacity(0.7), radius: 14)
            HStack {
                switch face {
                case .timer:
                    ProgressRing(value: 0.7, color: .islandTimer, lineWidth: 3).frame(width: 18, height: 18)
                    Spacer()
                    Text("24:59").font(.islandTitle).monospacedDigit().foregroundStyle(Color.islandTimer)
                case .music:
                    Image(systemName: "music.note").foregroundStyle(Color.islandSound)
                    Spacer()
                    WaveformView(isPlaying: true, color: NSColor(Color.islandSound)).frame(width: 22, height: 14)
                case .done:
                    Image(systemName: "cup.and.saucer.fill").foregroundStyle(Color.islandBreak)
                    Spacer()
                    Text("Time for a break").font(.islandTitle)
                }
            }
            .padding(.horizontal, 18)
            .frame(width: width)
            .id(face)
            .transition(.blurReplace)
        }
        .frame(height: 76)
        .animation(IslandMotion.contentIn, value: face)
        .accessibilityHidden(true)
        .task {
            guard !IslandMotion.reduceMotion else { return }
            // Two rounds are enough to understand it.
            for next in [Face.music, .done, .timer, .music, .done] {
                try? await Task.sleep(for: .seconds(1.8))
                guard !Task.isCancelled else { return }
                face = next
            }
        }
    }

    private var width: Double { face == .done ? 210 : 136 }

    private var color: Color {
        switch face {
        case .timer: .islandTimer
        case .music: .islandSound
        case .done: .islandBreak
        }
    }
}
