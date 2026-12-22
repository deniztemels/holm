import IslandCore
import SwiftUI

/// Shown on hover and for announcements: the single most important thing.
struct PeekView: View {
    var model: IslandModel

    var body: some View {
        Group {
            if let activity = model.focus {
                ActivityRow(activity: activity, perform: model.perform)
                    .id(activity.id)
                    .transition(.blurReplace)
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .medium))
                        .frame(width: 28, height: 28)
                        .background(.controlFill(.control), in: .circle)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("All clear")
                            .font(.islandTitle)
                        Text("Click to open")
                            .font(.islandDetail)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(.rect)
        .onTapGesture { model.open() }
        .accessibilityAction(named: "Open", { model.open() })
    }
}
