import SwiftUI

/// One line that slides by when it is too long, a few times and then rests at its beginning.
struct ScrollingText: View {
    private static let gap = 40.0
    private static let pointsPerSecond = 32.0
    private static let passes = 3

    var text: String
    @State private var length = 0.0
    @State private var room = 0.0
    @State private var offset = 0.0
    /// Apart from the way itself, so that the edge does not take as long.
    @State private var isSliding = false

    private var isTooLong: Bool { room > 0 && length > room + 1 && !IslandMotion.reduceMotion }

    var body: some View {
        // Keeps the height, and ends in an ellipsis where nothing may move.
        Text(text)
            .lineLimit(1)
            .opacity(isTooLong ? 0 : 1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: Double.self) { $0.size.width } action: { room = $0 }
            .background(alignment: .leading) {
                Text(text)
                    .fixedSize()
                    .hidden()
                    .onGeometryChange(for: Double.self) { $0.size.width } action: { length = $0 }
            }
            .overlay(alignment: .leading) {
                if isTooLong {
                    HStack(spacing: Self.gap) {
                        Text(text)
                        Text(text)
                    }
                    .fixedSize()
                    .offset(x: offset)
                }
            }
            .mask { fade }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
            .task(id: Run(text: text, isTooLong: isTooLong)) { await slide() }
    }

    private struct Run: Equatable {
        var text: String
        var isTooLong: Bool
    }

    /// Letters leave and enter softly. A text that fits has hard edges.
    private var fade: some View {
        HStack(spacing: 0) {
            LinearGradient(colors: [.black.opacity(isSliding ? 0 : 1), .black], startPoint: .leading, endPoint: .trailing)
                .frame(width: 12)
            Color.black
            LinearGradient(colors: [.black, .black.opacity(isTooLong ? 0 : 1)], startPoint: .leading, endPoint: .trailing)
                .frame(width: 18)
        }
        .animation(.easeOut(duration: 0.25), value: isSliding)
    }

    private func slide() async {
        offset = 0
        isSliding = false
        guard isTooLong else { return }
        let distance = length + Self.gap
        let duration = distance / Self.pointsPerSecond
        for _ in 0..<Self.passes {
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            isSliding = true
            withAnimation(.linear(duration: duration)) { offset = -distance }
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            // The second copy now stands where the first one began, so the jump back is invisible.
            var jump = Transaction()
            jump.disablesAnimations = true
            withTransaction(jump) { offset = 0 }
            // In a moment of its own, because nothing may move during the jump.
            await Task.yield()
            isSliding = false
        }
    }
}
