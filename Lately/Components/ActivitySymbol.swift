import IslandCore
import SwiftUI

extension Activity.Kind {
    var symbol: String {
        switch self {
        case .agentWaiting: "hand.raised.fill"
        case .timerFinished: "bell.fill"
        case .eventSoon: "calendar"
        case .batteryCritical: "battery.0percent"
        case .systemStrained: "gauge.with.dots.needle.100percent"
        case .timerRunning: "timer"
        case .agentRunning: "terminal.fill"
        case .agentFinished: "checkmark.circle.fill"
        case .music: "music.note"
        }
    }

    /// Only warnings have a color.
    var tint: AnyShapeStyle {
        switch self {
        case .batteryCritical: AnyShapeStyle(.red)
        case .systemStrained, .agentWaiting: AnyShapeStyle(.orange)
        default: AnyShapeStyle(.primary)
        }
    }

    var name: String {
        switch self {
        case .agentWaiting: "Claude needs you"
        case .timerFinished: "Finished timers"
        case .eventSoon: "Upcoming events"
        case .batteryCritical: "Low battery"
        case .systemStrained: "System problems"
        case .timerRunning: "Running timers"
        case .agentRunning: "Claude working"
        case .agentFinished: "Claude finished"
        case .music: "Music"
        }
    }
}

struct ActivityBadge: View {
    var kind: Activity.Kind

    var body: some View {
        Image(systemName: kind.symbol)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(kind.tint)
            .frame(width: 28, height: 28)
            .background(.controlFill(.control), in: .circle)
            .accessibilityHidden(true)
    }
}
