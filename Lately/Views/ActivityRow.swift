import IslandCore
import SwiftUI

/// Symbol, title, one line of detail and at most one action.
struct ActivityRow: View {
    var activity: Activity
    var perform: (Activity.Action) -> Void
    /// Set where a click on the text may open the matching screen.
    var open: ((IslandScreen) -> Void)?

    var body: some View {
        HStack(spacing: 10) {
            if let open, let screen = activity.kind.screen {
                Button { open(screen) } label: { summary }
                    .buttonStyle(PressableButtonStyle())
                    .keyboardReachable(in: .rect(cornerRadius: 14)) { open(screen) }
                    .accessibilityHint("Shows \(screen.title)")
            } else {
                summary
            }
            if let action = activity.action {
                ActionButton(action: action, perform: perform)
            }
        }
    }

    private var summary: some View {
        HStack(spacing: 10) {
            RowSymbol(symbol: activity.kind.symbol, tint: activity.kind.tint)
            VStack(alignment: .leading, spacing: 0) {
                Text(activity.title)
                    .font(.islandTitle)
                ActivityDetailText(activity: activity)
                    .font(.islandDetail)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
