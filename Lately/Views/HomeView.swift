import IslandCore
import SwiftUI

struct HomeView: View {
    var model: IslandModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let activity = model.activities.first {
                ActivityRow(activity: activity, perform: model.perform) { model.open($0) }
                    .reveal(0)
            } else {
                Text("All clear")
                    .font(.islandTitle)
                    .frame(maxWidth: .infinity, minHeight: 28)
                    .reveal(0)
            }
            let next = model.activities.dropFirst().prefix(2)
            let showsCalendar = next.count < 2 && !CalendarRows.isEmpty(model.calendar)
            if !next.isEmpty || showsCalendar {
                VStack(spacing: 6) {
                    ForEach(next) { activity in
                        ActivityRow(activity: activity, perform: model.perform) { model.open($0) }
                    }
                    if showsCalendar { CalendarRows(store: model.calendar) }
                }
                .reveal(1)
            }
            HStack(spacing: 8) {
                QuickButton(title: "Timer", symbol: "timer") { model.open(.timer) }
                QuickButton(title: model.shelf.files.isEmpty ? "Shelf" : "Shelf · \(model.shelf.files.count)", symbol: "tray.full") {
                    model.open(.shelf)
                }
                QuickButton(title: "Sound", symbol: "speaker.wave.2") { model.open(.sound) }
            }
            .reveal(2)
        }
        .padding(16)
    }
}
