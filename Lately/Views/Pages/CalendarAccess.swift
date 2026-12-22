import SwiftUI

/// Offers to show the calendar, or explains how to allow it later.
struct CalendarAccess: View {
    var store: CalendarStore

    var body: some View {
        if store.access == .notAsked {
            HStack(spacing: 12) {
                RowSymbol(symbol: "calendar", tint: .islandCalendar)
                Text("Show your events here")
                    .font(.islandTitle)
                Spacer(minLength: 0)
                TextButton(title: "Allow", isMain: true, color: .islandCalendar, action: store.requestAccess)
            }
        } else {
            Text("To see your events, allow Lately in System Settings › Privacy & Security › Calendars.")
                .font(.islandDetail)
                .foregroundStyle(Color.islandSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
