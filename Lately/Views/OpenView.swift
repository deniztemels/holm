import SwiftUI

struct OpenView: View {
    /// Positions on a page, whatever the page itself is doing.
    nonisolated static let space = "page"

    var model: IslandModel

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                switch model.screen {
                case .home: HomeView(model: model)
                case .timer: TimerScreen(store: model.timer) { [model] in model.ringMoved(to: $0) }.card()
                case .calendar: CalendarScreen(store: model.calendar).card()
                case .shelf: ShelfScreen(store: model.shelf).card()
                case .controls: ControlsScreen(model: model)
                case .edit: deeper { EditScreen(preferences: model.preferences).card() }
                case .welcome: WelcomeCard(model: model)
                }
            }
            .environment(\.cardsArrive, !model.isTurningPage)
            .padding(IslandLayout.openPadding)
            .padding(.bottom, model.screen.isPage ? IslandLayout.pagePadding - IslandLayout.openPadding : 0)
            .fixedSize(horizontal: false, vertical: true)
            .coordinateSpace(.named(Self.space))
            // Measured on the page itself, so the outline does not wait for the page that leaves.
            .onGeometryChange(for: Double.self) { $0.size.height } action: { [screen = model.screen] height in
                // Moving the outline while SwiftUI is still updating loses the change and freezes the shape.
                Task { model.contentHeightChanged(to: height, on: screen) }
            }
            .id(model.screen)
            .transition(PageTransition(model: model))
        }
    }

    private func deeper(@ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 18) {
            ScreenHeader(title: model.screen.title) { model.open(model.page) }
            content()
        }
    }
}
