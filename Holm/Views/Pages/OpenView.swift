import SwiftUI

struct OpenView: View {
    /// Positions on a page, whatever the page itself is doing.
    nonisolated static let space = "page"

    /// How long the dark ground waits for the words of the next song.
    private static let patience = Duration.seconds(10)

    var model: IslandModel

    var body: some View {
        ZStack(alignment: .top) {
            ForEach(model.mounted, id: \.self) { screen in
                page(screen)
                    .padding(IslandLayout.openPadding)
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
        .task(id: model.trackForLyrics) {
            if let track = model.trackForLyrics { await model.lyrics.load(track) }
        }
        // Between two songs the glass would get clear and dark again within a second.
        .task(id: model.hasWords) {
            if model.hasWords { return model.hadWords = true }
            try? await Task.sleep(for: Self.patience)
            if !Task.isCancelled { model.hadWords = false }
        }
        .onDisappear { model.hadWords = false }
    }

    @ViewBuilder private func page(_ screen: IslandScreen) -> some View {
        switch screen {
        case .home: HomeView(model: model)
        case .timer: TimerScreen(store: model.timer, stopwatch: model.stopwatch, apps: model.apps, preferences: model.preferences).readableOnGlass()
        case .calendar: CalendarScreen(store: model.calendar, reminders: model.reminders).readableOnGlass()
        case .shelf: ShelfScreen(model: model).readableOnGlass()
        case .clipboard: ClipboardScreen(model: model).readableOnGlass()
        case .controls: ControlsScreen(model: model)
        case .edit: deeper(screen) { EditScreen(preferences: model.preferences) }.readableOnGlass()
        case .welcome: WelcomeCard(model: model).readableOnGlass()
        case .lyrics: LyricsScreen(model: model)
        case .quickEntry: QuickEntryScreen(model: model).readableOnGlass()
        case .translation: deeper(screen) { TranslationScreen(model: model) }.readableOnGlass()
        }
    }

    private func deeper(_ screen: IslandScreen, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 18) {
            ScreenHeader(title: screen.title) { model.open(model.page) }
            content()
        }
    }
}
