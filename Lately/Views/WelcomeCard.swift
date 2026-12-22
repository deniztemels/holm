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
            row("hand.draw", .islandSound, "Swipe on it", "Sideways changes the track, up and down the volume")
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
                row("calendar", .islandCalendar, "Calendar", "Your next event and its Join button")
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
                row("gearshape.fill", .islandShelf, "Everything else", "Sound, screen, opening at login")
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
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.islandTitle)
                Text(detail)
                    .font(.islandDetail)
                    .foregroundStyle(Color.islandSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A small island that shows what the real one will do: a timer, music, a call for attention.
private struct WelcomeIsland: View {
    private enum Face: CaseIterable { case timer, music, done }

    @State private var face = Face.timer

    var body: some View {
        ZStack {
            Capsule()
                .fill(.black)
                .overlay { Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1) }
                .frame(width: width, height: face == .done ? 52 : 40)
                .shadow(color: color.opacity(0.7), radius: 14)
            HStack {
                switch face {
                case .timer:
                    ProgressRing(value: 0.7, color: .islandTimer, lineWidth: 3).frame(width: 18, height: 18)
                    Spacer()
                    Text("24:59").font(.islandTitle).monospacedDigit().foregroundStyle(Color.islandTimer)
                case .music:
                    Image(systemName: "music.note").foregroundStyle(Color.islandSound)
                    Spacer()
                    WaveformView(isPlaying: true, color: NSColor(Color.islandSound)).frame(width: 22, height: 14)
                case .done:
                    Image(systemName: "cup.and.saucer.fill").foregroundStyle(Color.islandBreak)
                    Spacer()
                    Text("Time for a break").font(.islandTitle)
                }
            }
            .padding(.horizontal, 18)
            .frame(width: width)
            .id(face)
            .transition(.blurReplace)
        }
        .frame(height: 76)
        .animation(IslandMotion.contentIn, value: face)
        .accessibilityHidden(true)
        .task {
            guard !IslandMotion.reduceMotion else { return }
            // Two rounds are enough to understand it.
            for next in [Face.music, .done, .timer, .music, .done] {
                try? await Task.sleep(for: .seconds(1.8))
                guard !Task.isCancelled else { return }
                face = next
            }
        }
    }

    private var width: Double { face == .done ? 210 : 136 }

    private var color: Color {
        switch face {
        case .timer: .islandTimer
        case .music: .islandSound
        case .done: .islandBreak
        }
    }
}
