import IslandCore
import SwiftUI

/// The pages of the open island along its lower edge. The dot of the current page opens into its name.
struct PageDots: View {
    static let height = 24.0

    var model: IslandModel

    var body: some View {
        HStack(spacing: 0) {
            ForEach(model.pages, id: \.self) { page in
                PageDot(page: page, isCurrent: model.page == page, news: model.news(on: page)?.kind.tint) { model.open(page) }
            }
        }
        .padding(.horizontal, 6)
        .frame(height: Self.height)
        // Dark enough to read on clear glass, whatever lies behind it.
        .smoked(in: .capsule, 0.72)
        .frame(width: IslandLayout.openWidth - 2 * IslandLayout.openPadding)
        .overlay(alignment: .trailing) {
            ZStack {
                if model.page == .home {
                    CircleButton(title: "Edit this page", symbol: "slider.horizontal.3", size: 26) { model.open(.edit) }
                        .smoked(in: .circle, 0.72)
                        .transition(.blurReplace)
                } else if model.page == .controls {
                    CircleButton(title: "Settings", symbol: "gearshape.fill", size: 26, action: model.openSettings)
                        .smoked(in: .circle, 0.72)
                        .transition(.blurReplace)
                }
            }
        }
        .animation(IslandMotion.page, value: model.page)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Pages")
    }
}

private struct PageDot: View {
    var page: IslandScreen
    var isCurrent: Bool
    /// Color of what goes on there.
    var news: Color?
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            ZStack {
                if isCurrent {
                    Text(page.title)
                        .font(.system(size: 12, weight: .semibold))
                        .fixedSize()
                        .padding(.horizontal, 7)
                        .transition(.blurReplace)
                } else {
                    Circle()
                        .fill(news ?? .primary.opacity(isHovered ? 0.9 : 0.5))
                        .frame(width: 6, height: 6)
                        .scaleEffect(isHovered ? 1.35 : 1)
                        .transition(.blurReplace)
                }
            }
            .frame(minWidth: 22, maxHeight: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering in withAnimation(.easeOut(duration: 0.15)) { isHovered = hovering } }
        .help(page.title)
        .keyboardReachable(in: .capsule, action: action)
        .accessibilityLabel(page.title)
        .accessibilityValue(news == nil ? "" : "Something goes on")
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}

/// Rides on the moving lower edge without re-evaluating the dots themselves.
struct AtLowerEdge: ViewModifier {
    var motion: FluidMotion

    func body(content: Content) -> some View {
        // Padding instead of an offset, because Tab walks through the layout and has to reach the content first.
        content.padding(.top, max(motion.bottom - PageDots.height - 10, 0))
    }
}
