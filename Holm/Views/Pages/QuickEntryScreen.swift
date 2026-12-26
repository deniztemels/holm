import IslandCore
import SwiftUI

/// Listens while somebody talks. The light around it grows with the voice.
private struct VoiceButton: View {
    var model: IslandModel

    var body: some View {
        let dictation = model.dictation, isListening = dictation.state == .listening
        CircleButton(title: isListening ? "Stop Listening" : "Say It", symbol: isListening ? "waveform" : "mic.fill", isOn: isListening) {
            if dictation.state == .blocked { SystemSettings.open(.microphone) } else { model.speakEntry() }
        }
        .background {
            if isListening {
                Circle()
                    .fill(.white.opacity(0.22))
                    .scaleEffect(1 + 0.5 * dictation.level)
                    .animation(IslandMotion.reduceMotion ? nil : .smooth(duration: 0.16), value: dictation.level)
            }
        }
        .opacity(dictation.state == .preparing || dictation.state == .writing ? 0.5 : 1)
        .animation(IslandMotion.control, value: dictation.state)
    }
}

/// One line to type into, and below it what it means. Words that say when light up while they are typed.
struct QuickEntryScreen: View {
    var model: IslandModel
    private var store: QuickEntryStore { model.quickEntry }

    var body: some View {
        // "In 20 min" moves on while nobody types.
        TimelineView(.everyMinute) { _ in
            let entry = store.entry
            HStack(spacing: 14) {
                RowSymbol(symbol: symbol(for: entry), tint: tint(for: entry), size: 44)
                    .contentTransition(IslandMotion.reduceMotion ? .identity : .symbolEffect(.replace))
                VStack(alignment: .leading, spacing: 2) {
                    line(for: entry)
                    HStack(spacing: 0) {
                        Text(detail(for: entry))
                            .font(.islandDetail)
                            .foregroundStyle(store.state == .failed ? Color.red : .islandSecondary)
                            .contentTransition(.opacity)
                        Spacer(minLength: 8)
                    }
                    .lineLimit(1)
                }
                if model.canAdd(entry), !model.dictation.isOn {
                    CircleButton(title: "Add", symbol: "return", action: model.addEntry)
                        .transition(.blurReplace)
                }
                if store.state == .typing || store.state == .failed { VoiceButton(model: model) }
            }
            .animation(IslandMotion.control, value: entry?.meaning)
            .animation(IslandMotion.control, value: store.state)
        }
        .frame(height: 52)
        .onDisappear { model.dictation.cancel() }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("New reminder or timer")
        .accessibilityValue(store.text)
    }

    private func line(for entry: QuickEntry?) -> some View {
        HStack(spacing: 2) {
            if !store.text.isEmpty {
                Text(colored(entry))
                    .lineLimit(1)
                    // The end is what is being typed.
                    .truncationMode(.head)
            }
            if store.state != .done {
                Capsule()
                    .fill(tint(for: entry))
                    .frame(width: 2, height: 24)
            }
            if store.text.isEmpty {
                Text("tomorrow 14:00 dentist")
                    .foregroundStyle(.white.opacity(0.35))
            }
            Spacer(minLength: 0)
        }
        .font(.system(size: 21, weight: .semibold))
        .frame(height: 28)
    }

    private func colored(_ entry: QuickEntry?) -> AttributedString {
        var result = AttributedString(store.text)
        for range in entry?.understood ?? [] {
            guard let range = Range(range, in: result) else { continue }
            result[range].foregroundColor = tint(for: entry)
        }
        return result
    }

    private func symbol(for entry: QuickEntry?) -> String {
        if store.state == .done { return "checkmark" }
        switch entry?.meaning {
        case .timer, .tooLong: return "timer"
        default: return "list.bullet"
        }
    }

    private func tint(for entry: QuickEntry?) -> Color {
        switch entry?.meaning {
        case .timer, .tooLong: .islandTimer
        default: .islandCalendar
        }
    }

    private func detail(for entry: QuickEntry?) -> String {
        switch model.dictation.state {
        case .preparing: return "One moment…"
        case .listening where store.text.isEmpty: return "Say it, for example “25 minutes”"
        case .blocked: return "The microphone is not allowed"
        case .failed where store.text.isEmpty: return "Nothing understood. Try again or type it"
        default: break
        }
        switch store.state {
        case .failed: return model.reminders.access == .denied ? "Allow Reminders in System Settings › Privacy" : "Could not be saved"
        case .done, .saving, .typing: break
        }
        switch entry?.meaning {
        case nil: return "A reminder, or a timer like 25 min"
        case .timer(let minutes):
            let isRunning = model.timer.timer.map { !$0.isFinished(at: .now) } ?? false
            return isRunning ? "Replaces the running timer" : "Timer, \(Self.name(ofMinutes: minutes))"
        case .tooLong: return "A timer runs for three hours at most"
        case .untitled: return "And what is it?"
        case .reminder(_, let due, let hasTime): return "\(store.state == .done ? "Added" : "Reminder"), \(Self.name(of: due, hasTime: hasTime))"
        }
    }

    private static func name(ofMinutes minutes: Int) -> String {
        let hours = minutes / 60, rest = minutes % 60
        return [hours > 0 ? "\(hours) h" : nil, rest > 0 ? "\(rest) min" : nil].compactMap(\.self).joined(separator: " ")
    }

    private static func name(of date: Date, hasTime: Bool) -> String {
        let calendar = Calendar.current
        let english = Locale(identifier: "en_US")
        let isThisYear = calendar.isDate(date, equalTo: .now, toGranularity: .year)
        let day = if calendar.isDateInToday(date) {
            "today"
        } else if calendar.isDateInTomorrow(date) {
            "tomorrow"
        } else {
            date.formatted((isThisYear ? Date.FormatStyle.dateTime.weekday(.wide).month().day() : .dateTime.weekday().month().day().year()).locale(english))
        }
        return hasTime ? "\(day) at \(date.formatted(date: .omitted, time: .shortened))" : day
    }
}
