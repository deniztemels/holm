import IslandCore
import SwiftUI

/// One thing at a time: the player, or else whatever matters most right now.
struct HomeView: View {
    var model: IslandModel
    @State private var hasAppeared = false

    var body: some View {
        if model.showsPlayer {
            VStack(spacing: 12) {
                PlayerSection(model: model)
                if let activity = model.homeless {
                    ActivityRow(activity: activity, perform: model.perform) { model.open($0) }
                        .transition(.blurReplace)
                }
            }
        } else if let activity = model.homeless ?? model.activities.first {
            ActivityRow(activity: activity, perform: model.perform) { model.open($0) }
                .frame(minHeight: 64)
        } else {
            VStack(spacing: 4) {
                Image(systemName: "checkmark")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Color.islandBreak)
                    .symbolEffect(.bounce, value: hasAppeared)
                    .padding(.bottom, 4)
                    .onAppear { hasAppeared = true }
                    .accessibilityHidden(true)
                Text("All clear")
                    .font(.islandHeadline)
                Text("Nothing needs you right now")
                    .font(.islandDetail)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 72)
            .accessibilityElement(children: .combine)
        }
    }
}
