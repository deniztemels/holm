import SwiftUI

@Observable
final class IslandModel {
    private(set) var mode = IslandMode.idle {
        didSet { onModeChange?() }
    }

    var isHovering = false
    var isPlaying = true
    var elapsed = 74.0
    var volume = 0.62
    var brightness = 0.78
    var isWiFiOn = true
    var isFocusOn = false
    private(set) var trackIndex = 0

    var track: Track { MockData.tracks[trackIndex] }

    @ObservationIgnored var onModeChange: (() -> Void)?
    @ObservationIgnored private var dismissTask: Task<Void, Never>?
    @ObservationIgnored private var demoTask: Task<Void, Never>?

    func expand() {
        dismissTask?.cancel()
        withAnimation(IslandMotion.morph) { mode = .expanded }
    }

    func collapse() {
        dismissTask?.cancel()
        demoTask?.cancel()
        settle()
    }

    /// Shows an announcement unless the user already has the island open.
    func present(_ event: IslandEvent) {
        guard !mode.isOpen else { return }
        dismissTask?.cancel()
        withAnimation(IslandMotion.morph) { mode = .event(event) }
        dismissTask = Task {
            try? await Task.sleep(for: .seconds(2.6))
            guard !Task.isCancelled else { return }
            settle()
        }
    }

    func skipTrack(by offset: Int) {
        let count = MockData.tracks.count
        withAnimation(IslandMotion.control) {
            trackIndex = (trackIndex + offset + count) % count
            elapsed = 0
        }
    }

    func togglePlayback() {
        withAnimation(IslandMotion.control) { isPlaying.toggle() }
    }

    func toggleWiFi() {
        withAnimation(IslandMotion.control) { isWiFiOn.toggle() }
    }

    func toggleFocus() {
        withAnimation(IslandMotion.control) { isFocusOn.toggle() }
    }

    /// Moves the mock playhead while the player is on screen.
    func advancePlayback() async {
        while isPlaying {
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            if elapsed + 1 >= track.duration { skipTrack(by: 1) }
            withAnimation(.linear(duration: 1)) { elapsed += 1 }
        }
    }

    func playDemo() {
        collapse()
        demoTask = Task {
            for event in IslandEvent.allCases {
                if event == .trackChanged { skipTrack(by: 1) }
                present(event)
                try? await Task.sleep(for: .seconds(3.3))
                guard !Task.isCancelled else { return }
            }
            expand()
        }
    }

    private func settle() {
        withAnimation(IslandMotion.collapse) { mode = .idle }
    }
}
