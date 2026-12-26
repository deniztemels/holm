import IslandCore
import SwiftUI

/// Symbol, title, one line of detail and at most one action.
struct ActivityRow: View {
    var activity: Activity
    var perform: (Activity.Action) -> Void
    /// Set where a click on the text may open the matching screen.
    var open: ((IslandScreen) -> Void)?
    /// Set where the row comes by itself.
    var isNews = false

    var body: some View {
        HStack(spacing: 12) {
            if let open, let screen = activity.kind.screen {
                Button { open(screen) } label: { summary }
                    .buttonStyle(PressableButtonStyle())
                    .keyboardReachable(in: .rect(cornerRadius: 14)) { open(screen) }
                    .accessibilityHint("Shows \(screen.title)")
            } else {
                summary
            }
            if let action = activity.action {
                ActionButton(action: action, color: activity.tint, perform: perform)
            }
        }
    }

    private var summary: some View {
        HStack(spacing: 12) {
            RowSymbol(symbol: activity.symbol ?? activity.kind.symbol, tint: activity.tint, isCalling: activity.kind.isCalling, isNews: isNews)
            ActivityText(activity: activity)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Takes all the width it can get.
struct ActivityText: View {
    var activity: Activity

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Group {
                if activity.kind == .music {
                    ScrollingText(text: activity.title)
                } else {
                    Text(activity.title)
                }
            }
            .font(.islandTitle)
            ActivityDetailText(activity: activity)
                .font(.islandDetail)
                .foregroundStyle(Color.islandSecondary)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
