import SwiftUI

struct OpenView: View {
    var model: IslandModel

    var body: some View {
        ZStack(alignment: .top) {
            switch model.screen {
            case .home:
                HomeView(model: model)
                    .transition(.liquid)
            case .timer:
                detail { TimerScreen(store: model.timer) }
            case .shelf:
                detail { ShelfScreen(store: model.shelf) }
            case .sound:
                detail { SoundScreen(store: model.audio) }
            case .system:
                detail { SystemScreen(store: model.system) }
            case .welcome:
                WelcomeCard(model: model)
                    .transition(.liquid)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: Double.self) { $0.size.height } action: { height in
            // Moving the outline while SwiftUI is still updating loses the change and freezes the shape.
            Task { model.contentHeightChanged(to: height) }
        }
    }

    private func detail(@ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 14) {
            ScreenHeader(title: model.screen.title) { model.open(.home) }
            content()
                .reveal(1)
        }
        .padding(16)
        .id(model.screen)
        .transition(.liquid)
    }
}
