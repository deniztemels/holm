import IslandCore
import SwiftUI

/// One thing at a time: the player, or else whatever matters most right now.
struct HomeView: View {
    var model: IslandModel

    var body: some View {
        if model.showsPlayer {
            PlayerSection(model: model)
        } else if let activity = model.activities.first {
            ActivityRow(activity: activity, perform: model.perform) { model.open($0) }
                .frame(minHeight: 64)
        } else {
            VStack(spacing: 4) {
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
