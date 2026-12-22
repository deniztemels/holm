import SwiftUI

/// The island as a drop area.
struct ReceivingView: View {
    var shelf: ShelfStore

    var body: some View {
        HStack(spacing: 12) {
            RowSymbol(symbol: shelf.receipt == nil ? "tray.and.arrow.down.fill" : "checkmark", tint: shelf.receipt == nil ? .islandShelf : .islandBreak)
                .contentTransition(.symbolEffect(.replace))
            Text(shelf.receipt ?? "Drop to keep on the shelf")
                .font(.islandTitle)
                .contentTransition(.opacity)
            Spacer(minLength: 0)
        }
        .animation(IslandMotion.contentIn, value: shelf.receipt)
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 28)
                .strokeBorder(.controlFill(.hovered), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                .padding(6)
        }
        .accessibilityElement(children: .combine)
    }
}
