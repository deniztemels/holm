import IslandCore
import SwiftUI

/// Everything that goes on besides music, most important first.
struct TodayScreen: View {
    private static let visibleRows = 3

    var model: IslandModel

    var body: some View {
        let activities = model.activities.filter { $0.kind != .music }.prefix(Self.visibleRows)
        let showsCalendar = activities.count < Self.visibleRows && model.preferences.shows(.calendar) && !CalendarRows.isEmpty(model.calendar)

        VStack(spacing: 14) {
            ForEach(activities) { activity in
                ActivityRow(activity: activity, perform: model.perform) { model.open($0) }
            }
            if showsCalendar { CalendarRows(store: model.calendar) }
            if activities.isEmpty, !showsCalendar {
                Text("Nothing planned")
                    .font(.islandTitle)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 56)
            }
        }
    }
}
