import IslandCore
import SwiftUI

struct HomeView: View {
    var model: IslandModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let activity = model.activities.first {
                ActivityRow(activity: activity, perform: model.perform)
                    .reveal(0)
            } else {
                Text("All clear")
                    .font(.islandTitle)
                    .frame(maxWidth: .infinity, minHeight: 28)
                    .reveal(0)
            }
            let next = model.activities.dropFirst().prefix(2)
            if !next.isEmpty {
                VStack(spacing: 6) {
                    ForEach(next) { activity in
                        ActivityRow(activity: activity, perform: model.perform)
                    }
                }
                .reveal(1)
            }
            HStack(spacing: 8) {
                QuickButton(title: "Timer", symbol: "timer") { model.open(.timer) }
            }
            .reveal(2)
        }
        .padding(16)
    }
}
