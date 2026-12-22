import IslandCore
import SwiftUI

/// Symbol, title, one line of detail and at most one action.
struct ActivityRow: View {
    var activity: Activity
    var perform: (Activity.Action) -> Void

    var body: some View {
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
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            if let action = activity.action {
                ActionButton(action: action, perform: perform)
            }
        }
    }
}
