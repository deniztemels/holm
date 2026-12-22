import SwiftUI

struct OpenView: View {
    /// Positions on a page, whatever the page itself is doing.
    nonisolated static let space = "page"

    var model: IslandModel

    var body: some View {
        ZStack(alignment: .top) {
            ForEach(model.mounted, id: \.self) { screen in
                page(screen)
                    .padding(IslandLayout.openPadding)
                    .padding(.bottom, screen.isPage ? IslandLayout.pagePadding - IslandLayout.openPadding : 0)
                    .fixedSize(horizontal: false, vertical: true)
                    .coordinateSpace(.named(Self.space))
                    // Measured on the page itself, so the outline does not wait for the page that leaves.
                    .onGeometryChange(for: Double.self) { $0.size.height } action: { height in
                        // Moving the outline while SwiftUI is still updating loses the change and freezes the shape.
                        Task { model.contentHeightChanged(to: height, on: screen) }
                    }
                    .modifier(OnPagePath(page: screen, model: model))
                    // Only looks until the fingers let go.
                    .allowsHitTesting(screen == model.screen)
                    .accessibilityHidden(screen != model.screen)
                    .transition(PageTransition(model: model))
            }
        }
    }

    @ViewBuilder private func page(_ screen: IslandScreen) -> some View {
        switch screen {
        case .home: HomeView(model: model)
        case .timer: TimerScreen(store: model.timer)
        case .calendar: CalendarScreen(store: model.calendar)
        case .shelf: ShelfScreen(model: model)
        case .clipboard: ClipboardScreen(model: model)
        case .controls: ControlsScreen(model: model)
        case .edit: deeper(screen) { EditScreen(preferences: model.preferences) }
        case .welcome: WelcomeCard(model: model)
        }
    }

    private func deeper(_ screen: IslandScreen, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 18) {
            ScreenHeader(title: screen.title) { model.open(model.page) }
            content()
        }
    }
}
