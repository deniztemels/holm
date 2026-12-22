import SwiftUI

/// The first launch. Explains the three ways in and asks for nothing.
struct WelcomeCard: View {
    var model: IslandModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Welcome to Lately")
                .font(.islandTitle)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity)
                .reveal(0)
            VStack(alignment: .leading, spacing: 8) {
                row("cursorarrow.rays", "Rest the pointer here", "A quick look at what matters now")
                row("cursorarrow.click", "Click", "Opens the whole panel")
                if model.shortcut.isActive, let shortcut = model.shortcut.shortcut {
                    row("keyboard", "Press \(shortcut.title)", "Opens it from any app")
                } else {
                    row("keyboard", "Choose a shortcut in Settings", "To open it from any app")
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
        .padding(16)
    }

    private func row(_ symbol: String, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 10) {
            RowSymbol(symbol: symbol)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.islandTitle)
                Text(detail)
                    .font(.islandDetail)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
