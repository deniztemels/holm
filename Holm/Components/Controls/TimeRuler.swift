import IslandCore
import SwiftUI

/// Chooses a number, mostly minutes, on a ruler that slides below a mark, like the timer in the Dynamic Island of an iPhone.
/// Can be dragged, thrown, scrolled, clicked and moved with the arrow keys.
struct TimeRuler<Label: View>: View {
    @Binding var minutes: Int
    private let name: String
    private let color: Color
    /// Drawn below the ruler with the minute that is under the mark right now, also while the ruler is still sliding.
    @ViewBuilder var label: (Int) -> Label

    private let ruler: MinuteRuler
    @State private var position: Double
    /// Where the ruler was when the finger touched it.
    @State private var start: Double?
    @State private var lastMove = Date.distantPast
    @State private var width = 1.0
    @State private var scrolls = 0
    @FocusState private var isFocused: Bool

    init(
        _ name: String = "Minutes", minutes: Binding<Int>, in range: ClosedRange<Int>, spacing: Double = 11.5, color: Color = .islandTimer,
        @ViewBuilder label: @escaping (Int) -> Label = { _ in EmptyView() }
    ) {
        _minutes = minutes
        self.name = name
        self.color = color
        ruler = MinuteRuler(spacing: spacing, range: range)
        self.label = label
        _position = State(initialValue: Double(minutes.wrappedValue))
    }

    var body: some View {
        RulerFace(position: position, ruler: ruler, color: color) {
            // Lies over the ruler only, and not over the buttons below it.
            Color.clear
                .contentShape(.rect)
                .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
                .gesture(drag)
                .overlay { ScrollWheelReader(followsContent: true, sidewaysStep: ruler.spacing, onScroll: scroll) }
                .overlay { FocusRing(outline: .rect(cornerRadius: 12), isFocused: isFocused) }
                .focusable(interactions: .edit)
                .focused($isFocused)
                .focusEffectDisabled()
                .onKeyPress(keys: [.leftArrow, .rightArrow]) { press in
                    let step = press.modifiers.contains(.shift) ? 5 : 1
                    glide(to: minutes + (press.key == .leftArrow ? -step : step))
                    return .handled
                }
                .accessibilityElement()
                .accessibilityLabel(name)
                .accessibilityValue("\(minutes)")
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: glide(to: minutes + 1)
                    case .decrement: glide(to: minutes - 1)
                    @unknown default: break
                    }
                }
        } label: { label($0) }
        .onChange(of: minutes) { if start == nil, ruler.rest(near: position) != minutes { glide(to: minutes) } }
        .task(id: scrolls) {
            guard scrolls > 0 else { return }
            // The fingers and what is left of their speed have stopped.
            try? await Task.sleep(for: .seconds(0.12))
            if !Task.isCancelled { glide(to: ruler.rest(near: position)) }
        }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if start == nil { start = position }
                lastMove = .now
                move(to: ruler.position(from: start ?? position, movedBy: value.translation.width))
            }
            .onEnded { value in
                let origin = start ?? position
                start = nil
                if abs(value.translation.width) < 3 {
                    glide(to: ruler.minute(at: value.location.x - width / 2, from: origin))
                } else {
                    // A finger that rested before it lifted throws nothing.
                    let isThrown = Date.now.timeIntervalSince(lastMove) < 0.08
                    glide(to: ruler.rest(near: ruler.position(from: origin, movedBy: (isThrown ? value.predictedEndTranslation : value.translation).width)))
                }
            }
    }

    private func scroll(by points: Double) {
        move(to: ruler.position(from: position, movedBy: points))
        scrolls += 1
    }

    private func move(to new: Double) {
        position = new
        let minute = ruler.rest(near: new)
        guard minute != minutes else { return }
        Haptics.step()
        minutes = minute
    }

    private func glide(to minute: Int) {
        let minute = ruler.rest(near: Double(minute))
        let distance = abs(Double(minute) - position)
        minutes = minute
        withAnimation(IslandMotion.reduceMotion ? nil : .spring(duration: (0.3 + distance * 0.012).clamped(to: 0.3...0.75), bounce: 0.12)) { position = Double(minute) }
    }
}

/// Everything that moves with the ruler. Animatable, so the time below counts along while the ruler glides.
private struct RulerFace<Touch: View, Label: View>: View, Animatable {
    private static var numbers: Double { 18 }
    private static var lines: Double { 30 }

    var position: Double
    var ruler: MinuteRuler
    var color: Color
    @ViewBuilder var touch: Touch
    @ViewBuilder var label: (Int) -> Label

    var animatableData: Double {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        VStack(spacing: 0) {
            Canvas { context, size in draw(in: context, size: size) }
                .frame(height: Self.numbers + Self.lines)
                .overlay { touch }
            Mark()
                .fill(color)
                .frame(width: 9, height: 7)
                .padding(.top, 5)
                .accessibilityHidden(true)
            label(ruler.rest(near: position))
        }
    }

    private func draw(in context: GraphicsContext, size: CGSize) {
        let middle = size.width / 2
        for minute in ruler.visible(at: position, length: size.width) {
            let x = middle + (Double(minute) - position) * ruler.spacing
            // Fades toward both ends, where the lines also get lower, as if the ruler were bent.
            let edge = smoothstep((middle - abs(x - middle)) / (middle * 0.55))
            guard edge > 0.01 else { continue }
            let light = MinuteRuler.light(of: minute, at: position)
            var line = context
            line.opacity = edge * (0.34 + 0.66 * light)
            let height = Self.lines * (0.62 + 0.38 * edge)
            let shape = CGRect(x: x - 1.75, y: Self.numbers + (Self.lines - height) / 2, width: 3.5, height: height)
            line.fill(Path(roundedRect: shape, cornerRadius: 1.75), with: .color(color))
            guard ruler.spacing > 20 ? minute > 0 : minute.isMultiple(of: 5) else { continue }
            var number = context
            number.opacity = edge * (0.5 + 0.5 * light)
            number.draw(
                Text("\(minute)").font(.system(size: 11, weight: .semibold, design: .rounded)).foregroundStyle(color),
                at: CGPoint(x: x, y: 6)
            )
        }
    }
}

private struct Mark: Shape {
    nonisolated func path(in rect: CGRect) -> Path {
        // Drawn a little smaller and stroked round, so its corners are soft.
        let inner = rect.insetBy(dx: 1, dy: 1)
        var path = Path()
        path.move(to: CGPoint(x: inner.midX, y: inner.minY))
        path.addLine(to: CGPoint(x: inner.maxX, y: inner.maxY))
        path.addLine(to: CGPoint(x: inner.minX, y: inner.maxY))
        path.closeSubpath()
        return path.union(path.strokedPath(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)))
    }
}
