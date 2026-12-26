import IslandCore
import SwiftUI

/// The pages of the open island as small tabs below it. They drop out of its lower edge once it opens.
struct PageTabs: View {
    var model: IslandModel
    @State private var isDown = false
    @Namespace private var places

    var body: some View {
        let pages = model.pages
        let middle = Double(pages.count - 1) / 2
        HStack(spacing: 6) {
            ForEach(Array(pages.enumerated()), id: \.element) { index, page in
                PageTab(
                    page: page, isCurrent: model.page == page, news: model.news(on: page)?.kind.tint,
                    count: page == .shelf ? model.shelf.items.count : 0
                ) { model.open(page) }
                    // The middle ones let go first.
                    .modifier(Drop(isDown: isDown, delay: Self.delay(of: index, middle: middle)))
                    .matchedGeometryEffect(id: page, in: places)
            }
        }
        .overlay {
            Selection(page: model.page, isDown: isDown, delay: Self.delay(of: pages.firstIndex(of: model.page) ?? 0, middle: middle))
                .matchedGeometryEffect(id: model.page, in: places, isSource: false)
        }
        .frame(width: IslandLayout.openWidth, height: IslandLayout.tabHeight)
        .overlay(alignment: .leading) {
            ZStack {
                if model.page == .home { accessory("Edit this page", "slider.horizontal.3") { model.open(.edit) } }
            }
            .padding(.leading, 6)
            .modifier(Drop(isDown: isDown, delay: 0.24))
        }
        .overlay(alignment: .trailing) {
            HStack(spacing: 6) {
                if model.isPinned { accessory("Stop Keeping Open", "pin.fill", action: model.unpin) }
                accessory("Settings", "gearshape.fill", action: model.openSettings)
            }
            .padding(.trailing, 6)
            .modifier(Drop(isDown: isDown, delay: 0.24))
        }
        .animation(IslandMotion.tab, value: model.page)
        .animation(IslandMotion.control, value: model.isPinned)
        .onAppear { isDown = true }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Pages")
    }

    private static func delay(of index: Int, middle: Double) -> Double { 0.1 + abs(Double(index) - middle) * 0.035 }

    private func accessory(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        CircleButton(title: title, symbol: symbol, size: 28, action: action)
            .smoked(in: .circle, 0.8)
            .transition(.blurReplace)
    }
}

/// The color behind the current tab. One drop that glides from tab to tab and stretches on its way.
private struct Selection: View {
    var page: IslandScreen
    var isDown: Bool
    var delay: Double

    var body: some View {
        // Lies over the symbols, which have the same color and so do not change below it.
        Capsule()
            .fill(page.tint.opacity(0.2))
            .keyframeAnimator(initialValue: 0.0, trigger: IslandMotion.reduceMotion ? .home : page) { drop, stretch in
                drop.scaleEffect(x: 1 + stretch, y: 1 - stretch)
            } keyframes: { _ in
                CubicKeyframe(0.14, duration: 0.13)
                SpringKeyframe(0, duration: 0.42, spring: Spring(duration: 0.32, bounce: 0.35))
            }
            .modifier(Drop(isDown: isDown, delay: delay))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

private struct PageTab: View {
    var page: IslandScreen
    var isCurrent: Bool
    /// Color of what goes on there.
    var news: Color?
    /// How many files lie there.
    var count = 0
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: page.symbol)
                    .symbolRenderingMode(.monochrome)
                    .font(.system(size: 15, weight: .semibold))
                    .scaleEffect(isHovered && !isCurrent ? 1.12 : 1)
                    .frame(width: 20)
                if isCurrent {
                    Text(page.title)
                        .font(.islandBody)
                        .fixedSize()
                        .transition(.blurReplace)
                }
            }
            .foregroundStyle(isCurrent || isHovered ? page.tint : .white.opacity(0.8))
            .padding(.horizontal, isCurrent ? 12 : 8)
            .frame(height: IslandLayout.tabHeight)
            // A name that leaves must not lie across the next tab.
            .clipShape(.capsule)
            .background(page.tint.opacity(isHovered && !isCurrent ? 0.12 : 0), in: .capsule)
            // As black as the island they come from, so they read over any window.
            .background(.black.opacity(0.82), in: .capsule)
            .overlay { Capsule().strokeBorder(.white.opacity(0.14), lineWidth: 0.75) }
            .overlay(alignment: .topTrailing) {
                if count > 0, !isCurrent {
                    Text("\(count)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(count)))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 4)
                        .frame(minWidth: 15, minHeight: 15)
                        .background(page.tint, in: .capsule)
                        .overlay { Capsule().stroke(.black, lineWidth: 1.5) }
                        .offset(x: 3, y: -2)
                        .transition(.scale.combined(with: .opacity))
                } else if let news, !isCurrent {
                    Circle()
                        .fill(news)
                        .frame(width: 8, height: 8)
                        .overlay { Circle().stroke(.black, lineWidth: 1.5) }
                        .offset(x: -1, y: 1)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(IslandMotion.control, value: count)
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered, animation: .easeOut(duration: 0.15))
        .help(page.title)
        .keyboardReachable(in: .capsule, action: action)
        .accessibilityLabel(page.title)
        .accessibilityValue(count > 0 ? "\(count) files" : news == nil ? "" : "Something goes on")
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}

/// Falls from behind the lower edge of the island into its place.
private struct Drop: ViewModifier {
    var isDown: Bool
    var delay: Double

    func body(content: Content) -> some View {
        let isBehind = !isDown && !IslandMotion.reduceMotion
        content
            .scaleEffect(isBehind ? 0.5 : 1)
            .offset(y: isBehind ? -IslandLayout.tabReach : 0)
            .opacity(isDown ? 1 : 0)
            .animation(IslandMotion.reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.5, bounce: 0.32).delay(delay), value: isDown)
    }
}

/// All tabs slip back into the island together, faster than they came.
struct TabsLeave: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        let hasLeft = phase == .didDisappear
        content
            .scaleEffect(hasLeft && !IslandMotion.reduceMotion ? 0.7 : 1, anchor: .top)
            .offset(y: hasLeft && !IslandMotion.reduceMotion ? -IslandLayout.tabReach : 0)
            .opacity(hasLeft ? 0 : 1)
            .animation(.easeOut(duration: 0.16), value: phase)
    }
}

/// Rides on the moving lower edge without re-evaluating the tabs themselves.
struct BelowLowerEdge: ViewModifier {
    var motion: FluidMotion

    func body(content: Content) -> some View {
        // Padding instead of an offset, because Tab walks through the layout and has to reach the content first.
        content.padding(.top, motion.bottom + IslandLayout.tabGap)
    }
}

private extension IslandScreen {
    var symbol: String {
        switch self {
        case .home, .edit, .welcome, .lyrics, .quickEntry, .translation: "house.fill"
        case .timer: "timer"
        case .calendar: "calendar"
        case .shelf: "tray.fill"
        case .clipboard: "list.clipboard.fill"
        case .controls: "switch.2"
        }
    }

    var tint: Color {
        switch self {
        case .home, .controls, .edit, .welcome, .lyrics, .quickEntry, .translation: .white
        case .timer: .islandTimer
        case .calendar: .islandCalendar
        case .shelf: .islandShelf
        case .clipboard: .islandClipboard
        }
    }
}
