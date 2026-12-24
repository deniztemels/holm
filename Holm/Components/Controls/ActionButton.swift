import IslandCore
import SwiftUI

extension Activity.Action {
    var title: String {
        switch self {
        case .join: "Join"
        case .completeReminder: "Done"
        case .stopTimer: "Done"
        case .letSleep: "End"
        case .muteMicrophone: "Mute"
        case .unmuteMicrophone: "Unmute"
        case .addToShelf: "Put on the Shelf"
        case .eject: "Eject"
        case .pauseTimer: "Pause"
        case .resumeTimer: "Resume"
        case .togglePlayback: "Pause"
        case .startBreak: "Start"
        case .startFocus: "Start"
        }
    }

    /// Actions with a symbol are secondary. The others are the one thing to do and are filled.
    var symbol: String? {
        switch self {
        case .join, .completeReminder, .stopTimer, .letSleep, .startBreak, .startFocus, .eject: nil
        case .pauseTimer: "pause.fill"
        case .resumeTimer: "play.fill"
        case .togglePlayback: "pause.fill"
        case .muteMicrophone: "mic.slash.fill"
        case .unmuteMicrophone: "mic.fill"
        case .addToShelf: "tray.and.arrow.down.fill"
        }
    }
}

struct ActionButton: View {
    var action: Activity.Action
    var color: Color
    var perform: (Activity.Action) -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: run) {
            if let symbol = action.symbol {
                Label(action.title, systemImage: symbol)
                    .labelStyle(.iconOnly)
                    .font(.islandBody)
                    .frame(width: 36, height: 36)
                    .foregroundStyle(fill)
                    .background(fill.opacity(isHovered ? 0.36 : 0.24), in: .circle)
            } else {
                Text(action.title)
                    .fixedSize()
                    .font(.islandTitle)
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16)
                    .frame(height: 34)
                    .background(fill.opacity(isHovered ? 0.85 : 1), in: .capsule)
            }
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { isHovered = $0 }
        .help(action.title)
        .keyboardReachable(in: .capsule, action: run)
    }

    /// A break is offered in the color of the break, not of the timer that just ended.
    private var fill: Color {
        switch action {
        case .startBreak, .join: .islandBreak
        default: color
        }
    }

    private func run() { perform(action) }
}
