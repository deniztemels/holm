import IslandCore
import SwiftUI

/// The first launch in three short steps. Asks for nothing unless a button is pressed.
struct WelcomeCard: View {
    private enum Step: Int, CaseIterable { case hello, gestures, choices }

    var model: IslandModel
    @State private var step = Step.hello
    @State private var movesForward = true

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                switch step {
                case .hello: hello.transition(slide)
                case .gestures: gestures.transition(slide)
                case .choices: choices.transition(slide)
                }
            }
            .frame(maxWidth: .infinity)
            footer
        }
        .animation(IslandMotion.page, value: step)
    }

    // MARK: Steps

    private var hello: some View {
        VStack(spacing: 14) {
            WelcomeIsland()
            VStack(spacing: 4) {
                Text("Welcome to Lately")
                    .font(.system(size: 22, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                Text("One place at the top of your screen\nfor the one thing that matters now.")
                    .font(.islandDetail)
                    .foregroundStyle(Color.islandSecondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var gestures: some View {
        VStack(alignment: .leading, spacing: 12) {
            title("Around the island")
            row("cursorarrow.rays", .islandTimer, "Rest the pointer on it", "A quick look at what matters now")
            row("cursorarrow.click", .islandCalendar, "Click it", "Opens everything. A right click has shortcuts")
            row("hand.draw", .islandSound, "Swipe on it", "Sideways for the track, up for more volume")
            if model.shortcut.isActive, let shortcut = model.shortcut.shortcut {
                row("keyboard", .islandShelf, "Press \(shortcut.title)", "Opens it from any app")
            } else {
                row("keyboard", .islandShelf, "Choose a shortcut in Settings", "To open it from any app")
            }
        }
    }

    private var choices: some View {
        VStack(alignment: .leading, spacing: 12) {
            title("Make it yours")
            HStack(spacing: 12) {
                row("calendar", .islandCalendar, "Calendar", "Next event, Join button")
                switch model.calendar.access {
                case .allowed:
                    Image(systemName: "checkmark")
                        .font(.islandTitle)
                        .foregroundStyle(Color.islandBreak)
                        .accessibilityLabel("Allowed")
                case .notAsked: TextButton(title: "Allow…", action: model.calendar.requestAccess)
                case .denied: EmptyView()
                }
            }
            HStack(spacing: 12) {
                row("slider.horizontal.3", .islandAgent, "The first page", "Pick what it shows, in your order")
                TextButton(title: "Edit") { model.open(.edit) }
            }
            HStack(spacing: 12) {
                row("gearshape.fill", .islandShelf, "Everything else", "Sound, screen, login")
                TextButton(title: "Settings…", action: model.openSettings)
            }
        }
    }

    // MARK: Parts

    private var footer: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                ForEach(Step.allCases, id: \.self) { step in
                    Capsule()
                        .fill(.white.opacity(step == self.step ? 0.95 : 0.4))
                        .frame(width: step == self.step ? 18 : 6, height: 6)
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 22)
            .smoked(in: .capsule)
            .accessibilityElement()
            .accessibilityLabel("Step \(step.rawValue + 1) of \(Step.allCases.count)")
            Spacer()
            if let previous = Step(rawValue: step.rawValue - 1) {
                TextButton(title: "Back") { go(to: previous, forward: false) }
            }
            if let next = Step(rawValue: step.rawValue + 1) {
                TextButton(title: "Next", isMain: true, color: .islandTimer) { go(to: next, forward: true) }
            } else {
                TextButton(title: "Got It", isMain: true, color: .islandTimer, action: model.close)
            }
        }
    }

    private func go(to step: Step, forward: Bool) {
        movesForward = forward
        self.step = step
    }

    private var slide: AnyTransition {
        if IslandMotion.reduceMotion { return .opacity }
        let distance = movesForward ? 60.0 : -60
        return .asymmetric(
            insertion: .offset(x: distance).combined(with: .opacity), removal: .offset(x: -distance).combined(with: .opacity)
        )
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(.islandHeadline)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity)
    }

    private func row(_ symbol: String, _ color: Color, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 12) {
            RowSymbol(symbol: symbol, tint: color)
            TextPair(title: title, detail: detail, spacing: 0)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}
