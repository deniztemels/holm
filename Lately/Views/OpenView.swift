import SwiftUI

struct OpenView: View {
    var model: IslandModel

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                switch model.screen {
                case .home: HomeView(model: model)
                case .timer: TimerScreen(store: model.timer)
                case .calendar: CalendarScreen(store: model.calendar)
                case .shelf: ShelfScreen(store: model.shelf)
                case .tools: ToolsScreen(model: model)
                case .sound: deeper { SoundScreen(store: model.audio) }
                case .system: deeper { SystemScreen(store: model.system) }
                case .welcome: WelcomeCard(model: model)
                }
            }
            .padding(IslandLayout.openPadding)
            .padding(.bottom, model.screen.isPage ? IslandLayout.pagePadding - IslandLayout.openPadding : 0)
            .fixedSize(horizontal: false, vertical: true)
            // Measured on the page itself, so the outline does not wait for the page that leaves.
            .onGeometryChange(for: Double.self) { $0.size.height } action: { height in
                // Moving the outline while SwiftUI is still updating loses the change and freezes the shape.
                Task { model.contentHeightChanged(to: height) }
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
