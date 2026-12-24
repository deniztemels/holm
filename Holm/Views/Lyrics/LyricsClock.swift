import IslandCore
import SwiftUI

/// Draws its content again only when another line begins.
struct LyricsClock<Content: View>: View {
    /// The light moves for a moment before a line stands there, so it sets off a little early.
    private static var lead: Double { 0.2 }

    var lyrics: Lyrics
    var progress: TrackProgress
    @ViewBuilder var content: (Int?) -> Content

    var body: some View {
        TimelineView(Schedule(dates: lyrics.lines.compactMap { progress.date(at: $0.start - Self.lead) })) { _ in
            // Asked for now and not for the date of the schedule, which lies in the past after a rest.
            content(lyrics.index(at: progress.position(at: .now) + Self.lead + 0.02))
        }
    }

    private struct Schedule: TimelineSchedule {
        var dates: [Date]

        func entries(from start: Date, mode: TimelineScheduleMode) -> [Date] { [start] + dates.filter { $0 > start } }
    }
}
