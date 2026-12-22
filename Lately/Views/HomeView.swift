import IslandCore
import SwiftUI

/// Now, next, music, screens. Empty sections leave no gap.
struct HomeView: View {
    var model: IslandModel

    var body: some View {
        // Music has a section of its own.
        let activities = model.activities.filter { $0.kind != .music }
        let next = activities.dropFirst().prefix(2)
        let showsCalendar = next.count < 2 && !CalendarRows.isEmpty(model.calendar)

        VStack(spacing: 12) {
            if let activity = activities.first {
                ActivityRow(activity: activity, perform: model.perform) { model.open($0) }
                    .reveal(0)
            } else if model.music.state == nil {
                Text("All clear")
                    .font(.islandTitle)
                    .frame(maxWidth: .infinity, minHeight: 28)
                    .reveal(0)
            }
            if !next.isEmpty || showsCalendar {
                VStack(spacing: 6) {
                    ForEach(next) { activity in
                        ActivityRow(activity: activity, perform: model.perform) { model.open($0) }
                    }
                    if showsCalendar { CalendarRows(store: model.calendar) }
                }
                .reveal(1)
            }
            if model.music.state != nil {
                PlayerSection(music: model.music, audio: model.audio)
                    .reveal(2)
            }
            HStack(spacing: 8) {
                QuickButton(title: "Timer", symbol: "timer") { model.open(.timer) }
                QuickButton(title: model.shelf.files.isEmpty ? "Shelf" : "Shelf · \(model.shelf.files.count)", symbol: "tray.full") {
                    model.open(.shelf)
                }
                QuickButton(title: "Sound", symbol: "speaker.wave.2") { model.open(.sound) }
            }
            .reveal(3)
        }
        .padding(16)
    }
}
