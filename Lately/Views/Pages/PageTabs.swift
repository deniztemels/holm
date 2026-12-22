import IslandCore
import SwiftUI

/// The pages of the open island as small tabs below it. They drop out of its lower edge once it opens.
struct PageTabs: View {
    var model: IslandModel
    @State private var isDown = false

    var body: some View {
        let pages = model.pages
        let middle = Double(pages.count - 1) / 2
        HStack(spacing: 6) {
            ForEach(Array(pages.enumerated()), id: \.element) { index, page in
                PageTab(page: page, isCurrent: model.page == page, news: model.news(on: page)?.kind.tint) { model.open(page) }
                    // The middle ones let go first.
                    .modifier(Drop(isDown: isDown, delay: 0.1 + abs(Double(index) - middle) * 0.035))
            }
        }
        .frame(width: IslandLayout.openWidth, height: IslandLayout.tabHeight)
        .overlay(alignment: .trailing) {
            ZStack {
                if model.page == .home {
                    accessory("Edit this page", "slider.horizontal.3") { model.open(.edit) }
                } else if model.page == .controls {
                    accessory("Settings", "gearshape.fill", action: model.openSettings)
                }
            }
            .padding(.trailing, 6)
            .modifier(Drop(isDown: isDown, delay: 0.24))
        }
        .animation(IslandMotion.page, value: model.page)
        .onAppear { isDown = true }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Pages")
    }

    private func accessory(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        CircleButton(title: title, symbol: symbol, size: 28, action: action)
            .smoked(in: .circle, 0.8)
            .transition(.blurReplace)
    }
}

private struct PageTab: View {
    var page: IslandScreen
    var isCurrent: Bool
    /// Color of what goes on there.
    var news: Color?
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
            .background(page.tint.opacity(isCurrent ? 0.2 : isHovered ? 0.12 : 0), in: .capsule)
            // As black as the island they come from, so they read over any window.
            .background(.black.opacity(0.82), in: .capsule)
            .overlay { Capsule().strokeBorder(.white.opacity(0.14), lineWidth: 0.75) }
            .overlay(alignment: .topTrailing) {
                if let news, !isCurrent {
                    Circle()
                        .fill(news)
                        .frame(width: 8, height: 8)
                        .overlay { Circle().stroke(.black, lineWidth: 1.5) }
                        .offset(x: -1, y: 1)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered, animation: .easeOut(duration: 0.15))
        .help(page.title)
        .keyboardReachable(in: .capsule, action: action)
        .accessibilityLabel(page.title)
        .accessibilityValue(news == nil ? "" : "Something goes on")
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
        case .home, .edit, .welcome: "house.fill"
        case .timer: "timer"
        case .calendar: "calendar"
        case .shelf: "tray.fill"
        case .clipboard: "list.clipboard.fill"
        case .controls: "switch.2"
        }
    }

    var tint: Color {
        switch self {
        case .home, .controls, .edit, .welcome: .white
        case .timer: .islandTimer
        case .calendar: .islandCalendar
        case .shelf: .islandShelf
        case .clipboard: .islandClipboard
        }
    }
}
