import IslandCore
import SwiftUI

/// Chooses what the Now page is made of. Works like the edit mode of an iPhone: plus, minus and a handle to drag.
struct EditScreen: View {
    private static let rowHeight = 46.0

    var preferences: Preferences
    @State private var dragged: HomeList.Module?
    /// Where the dragged row started, and how far the pointer has moved since.
    @State private var origin = 0
    @State private var distance = 0.0

    var body: some View {
        let shown = preferences.home.shown

        VStack(spacing: 0) {
            ForEach(shown + preferences.home.hidden, id: \.self) { module in
                let index = shown.firstIndex(of: module)
                EditRow(module: module, isShown: index != nil) {
                    preferences.home.toggle(module)
                } handle: {
                    if let index {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Color.islandSecondary)
                            .frame(width: 44, height: Self.rowHeight)
                            .contentShape(.rect)
                            .gesture(drag(module, at: index))
                            .accessibilityLabel("Move \(module.title)")
                            .accessibilityAction(named: "Move Up") { preferences.home.move(module, to: index - 1) }
                            .accessibilityAction(named: "Move Down") { preferences.home.move(module, to: index + 1) }
                    }
                }
                .padding(.leading, 8)
                .frame(height: Self.rowHeight - 4)
                .background(.controlFill(dragged == module ? .control : .clear), in: .rect(cornerRadius: 21))
                .smoked(in: .rect(cornerRadius: 21), 0.3)
                .padding(.vertical, 2)
                .scaleEffect(dragged == module ? 1.02 : 1)
                .offset(y: dragged == module ? distance - Double((index ?? origin) - origin) * Self.rowHeight : 0)
                .zIndex(dragged == module ? 1 : 0)
                // The row under the pointer follows it directly. Only the others move aside.
                .animation(dragged == module ? nil : IslandMotion.control, value: preferences.home)
                .animation(IslandMotion.control, value: dragged)
            }
        }
    }

    private func drag(_ module: HomeList.Module, at index: Int) -> some Gesture {
        DragGesture(minimumDistance: 2, coordinateSpace: .named(OpenView.space))
            .onChanged { value in
                if dragged != module {
                    dragged = module
                    origin = index
                }
                distance = value.translation.height
                let target = origin + Int((distance / Self.rowHeight).rounded())
                let last = preferences.home.shown.count - 1
                preferences.home.move(module, to: min(max(target, 0), last))
            }
            .onEnded { _ in
                dragged = nil
                distance = 0
            }
    }
}

private struct EditRow<Handle: View>: View {
    var module: HomeList.Module
    var isShown: Bool
    var toggle: () -> Void
    @ViewBuilder var handle: Handle

    var body: some View {
        HStack(spacing: 12) {
            CircleButton(
                title: isShown ? "Remove \(module.title)" : "Add \(module.title)", symbol: isShown ? "minus" : "plus", size: 28, action: toggle
            )
            Image(systemName: module.symbol)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(module.color)
                .saturation(isShown ? 1 : 0.4)
                .frame(width: 24)
            Text(module.title)
                .font(.islandTitle)
                .foregroundStyle(isShown ? Color.white : Color.islandSecondary)
            Spacer(minLength: 0)
            handle
        }
    }
}

extension HomeList.Module {
    var title: String {
        switch self {
        case .music: "Music"
        case .timer: "Timer and Pomodoro"
        case .event: "Next event"
        case .system: "System"
        case .sound: "Sound"
        case .shelf: "Shelf"
        }
    }

    var symbol: String {
        switch self {
        case .music: "music.note"
        case .timer: "timer"
        case .event: "calendar"
        case .system: "gauge.with.dots.needle.50percent"
        case .sound: "speaker.wave.2.fill"
        case .shelf: "tray.fill"
        }
    }

    var color: Color {
        switch self {
        case .music, .sound: .islandSound
        case .timer: .islandTimer
        case .event: .islandCalendar
        case .system: .islandBreak
        case .shelf: .islandShelf
        }
    }
}
