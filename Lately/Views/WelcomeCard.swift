import SwiftUI

/// The first launch. Explains the three ways in and asks for nothing.
struct WelcomeCard: View {
    var model: IslandModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Welcome to Lately")
                .font(.islandHeadline)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity)
                .reveal(0)
            VStack(alignment: .leading, spacing: 12) {
                row("cursorarrow.rays", .islandTimer, "Rest the pointer here", "A quick look at what matters now")
                row("cursorarrow.click", .islandCalendar, "Click", "Opens the whole panel")
                if model.shortcut.isActive, let shortcut = model.shortcut.shortcut {
                    row("keyboard", .islandShelf, "Press \(shortcut.title)", "Opens it from any app")
                } else {
                    row("keyboard", .islandShelf, "Choose a shortcut in Settings", "To open it from any app")
                }
            }
            .reveal(1)
            HStack(spacing: 8) {
                Spacer()
                TextButton(title: "Settings…", action: model.openSettings)
                TextButton(title: "Got It", isMain: true, action: model.close)
            }
            .reveal(2)
        }
    }

    private func row(_ symbol: String, _ color: Color, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 12) {
            RowSymbol(symbol: symbol, tint: color)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.islandTitle)
                Text(detail)
                    .font(.islandDetail)
                    .foregroundStyle(Color.islandSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
