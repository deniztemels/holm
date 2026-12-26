import IslandCore
import SwiftUI

/// The modules the user chose, in their order, and a timer that runs. What needs attention and cannot be seen otherwise comes last.
/// Nothing here stands on a pane. Everything lies on the island itself.
struct HomeView: View {
    var model: IslandModel

    var body: some View {
        let hasClock = (model.timer.timer != nil || model.stopwatch.watch != nil) && model.preferences.shows(.timer)
        let modules = model.preferences.home.modules(hasPlayer: model.showsPlayer, hasClock: hasClock)

        VStack(spacing: 18) {
            ForEach(modules, id: \.self) { module in
                content(of: module)
                    .transition(.blurReplace)
            }
            if let activity = model.homeless {
                ActivityRow(activity: activity, perform: model.perform) { model.open($0) }
                    .readableOnGlass()
                    .transition(.blurReplace)
            } else if modules.isEmpty {
                AllClear()
                    .readableOnGlass()
            }
        }
        .animation(IslandMotion.contentIn, value: modules)
        .animation(IslandMotion.contentIn, value: model.homeless)
    }

    @ViewBuilder private func content(of module: HomeList.Module) -> some View {
        switch module {
        // Every part of the player has a halo of its own, because only some of them move.
        case .music: PlayerSection(model: model)
        case .timer: TimerModule(store: model.timer, stopwatch: model.stopwatch).readableOnGlass()
        case .event: EventModule(store: model.calendar).readableOnGlass()
        case .system: SystemFigures(store: model.system).readableOnGlass()
        case .sound: SoundControls(store: model.audio).readableOnGlass()
        case .shelf: ShelfModule(store: model.shelf) { model.open(.shelf) }.readableOnGlass()
        }
    }
}

private struct AllClear: View {
    @State private var hasAppeared = false

    var body: some View {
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
                .foregroundStyle(Color.islandSecondary)
        }
        .frame(maxWidth: .infinity, minHeight: 72)
        .accessibilityElement(children: .combine)
    }
}

/// The clocks that run, or one tap to start a timer.
private struct TimerModule: View {
    var store: TimerStore
    var stopwatch: StopwatchStore

    var body: some View {
        if store.timer == nil, stopwatch.watch == nil {
            HStack(spacing: 8) {
                RowSymbol(symbol: "timer", tint: .islandTimer)
                Spacer(minLength: 0)
                TextButton(title: "5 min") { store.start(minutes: 5) }
                TextButton(title: "25 min") { store.start(minutes: 25) }
                TextButton(title: "Pomodoro", isMain: true, color: .islandTimer) { store.startPomodoro() }
            }
        } else {
            VStack(spacing: 16) {
                if store.timer != nil { TimerSection(store: store).transition(.blurReplace) }
                if stopwatch.watch != nil { StopwatchView(store: stopwatch, showsLaps: false).transition(.blurReplace) }
            }
            .animation(IslandMotion.contentIn, value: store.timer == nil)
            .animation(IslandMotion.contentIn, value: stopwatch.watch == nil)
        }
    }
}

private struct EventModule: View {
    var store: CalendarStore

    var body: some View {
        if store.access == .allowed {
            if let event = CalendarEvent.next(in: store.events, now: .now) {
                EventRow(event: event, now: .now, showsDay: true)
            } else {
                HStack(spacing: 12) {
                    RowSymbol(symbol: "calendar", tint: .islandCalendar)
                    Text("Nothing planned this week")
                        .font(.islandTitle)
                    Spacer(minLength: 0)
                }
            }
        } else {
            CalendarAccess(store: store)
        }
    }
}

private struct ShelfModule: View {
    var store: ShelfStore
    var open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(spacing: 12) {
                RowSymbol(symbol: "tray.fill", tint: .islandShelf)
                Text(store.items.isEmpty ? "Shelf is empty" : ShelfItem.count(store.items))
                    .font(.islandTitle)
                Spacer(minLength: 0)
                HStack(spacing: -10) {
                    ForEach(store.items.prefix(4), id: \.self) { item in
                        ShelfPicture(item: item, size: 34)
                    }
                }
                .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .keyboardReachable(in: .rect(cornerRadius: 14), action: open)
        .accessibilityHint("Shows the shelf")
    }
}
