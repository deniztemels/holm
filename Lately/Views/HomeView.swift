import IslandCore
import SwiftUI

/// The modules the user chose, in their order. What needs attention and has no page of its own comes last.
struct HomeView: View {
    var model: IslandModel

    var body: some View {
        let modules = model.preferences.home.shown.filter(isVisible)

        VStack(spacing: 18) {
            ForEach(modules, id: \.self) { module in
                content(of: module)
                    .transition(.blurReplace)
            }
            if let activity = model.homeless {
                ActivityRow(activity: activity, perform: model.perform) { model.open($0) }
                    .transition(.blurReplace)
            } else if modules.isEmpty {
                AllClear()
            }
        }
        .animation(IslandMotion.contentIn, value: modules)
        .animation(IslandMotion.contentIn, value: model.homeless)
    }

    /// Only the player has nothing to say while it is quiet.
    private func isVisible(_ module: HomeList.Module) -> Bool {
        module != .music || model.showsPlayer
    }

    @ViewBuilder private func content(of module: HomeList.Module) -> some View {
        switch module {
        case .music: PlayerSection(model: model)
        case .timer: TimerModule(store: model.timer)
        case .event: EventModule(store: model.calendar)
        case .system: SystemRings(store: model.system)
        case .sound: SoundControls(store: model.audio)
        case .shelf: ShelfModule(store: model.shelf) { model.open(.shelf) }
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

/// The running timer, or one tap to start one.
private struct TimerModule: View {
    var store: TimerStore

    var body: some View {
        if store.timer == nil {
            HStack(spacing: 8) {
                RowSymbol(symbol: "timer", tint: .islandTimer)
                Spacer(minLength: 0)
                TextButton(title: "5 min") { store.start(minutes: 5) }
                TextButton(title: "25 min") { store.start(minutes: 25) }
                TextButton(title: "Pomodoro", isMain: true, color: .islandTimer) { store.start(.classic) }
            }
        } else {
            TimerScreen(store: store)
        }
    }
}

private struct EventModule: View {
    var store: CalendarStore

    var body: some View {
        if store.access == .allowed {
            if let event = CalendarEvent.next(in: store.events, now: .now) {
                EventRow(event: event, now: .now, showsDay: true)
                    .padding(10)
                    .smoked(in: .rect(cornerRadius: 18))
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
                Text(store.files.isEmpty ? "Shelf is empty" : store.files.count == 1 ? "1 file" : "\(store.files.count) files")
                    .font(.islandTitle)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .smoked(in: .capsule)
                Spacer(minLength: 0)
                HStack(spacing: -10) {
                    ForEach(store.files.prefix(4), id: \.self) { url in
                        Image(nsImage: NSWorkspace.shared.icon(forFile: url.path(percentEncoded: false)))
                            .resizable()
                            .frame(width: 34, height: 34)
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
