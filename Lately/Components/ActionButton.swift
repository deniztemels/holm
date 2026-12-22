import IslandCore
import SwiftUI

extension Activity.Action {
    var title: String {
        switch self {
        case .join: "Join"
        case .stopTimer: "Done"
        case .pauseTimer: "Pause"
        case .resumeTimer: "Resume"
        case .togglePlayback: "Play or Pause"
        }
    }

    /// Actions with a symbol are secondary. The others are the one thing to do and get the accent color.
    var symbol: String? {
        switch self {
        case .join, .stopTimer: nil
        case .pauseTimer: "pause.fill"
        case .resumeTimer: "play.fill"
        case .togglePlayback: "playpause.fill"
        }
    }
}

struct ActionButton: View {
    var action: Activity.Action
    var perform: (Activity.Action) -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: run) {
            if let symbol = action.symbol {
                Label(action.title, systemImage: symbol)
                    .labelStyle(.iconOnly)
                    .font(.islandBody)
                    .frame(width: 28, height: 28)
                    .background(.controlFill(isHovered ? .hovered : .control), in: .circle)
            } else {
                Text(action.title)
                    .font(.islandTitle)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .frame(height: 28)
                    .background(.tint.opacity(isHovered ? 0.85 : 1), in: .capsule)
            }
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { isHovered = $0 }
        .help(action.title)
        .keyboardReachable(in: .capsule, action: run)
    }

    private func run() { perform(action) }
}
