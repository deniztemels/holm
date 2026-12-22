import SwiftUI

struct DetailRow: View {
    var title: String
    var symbol: String
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 12) {
            RowSymbol(symbol: symbol)
            Text(title)
                .font(.islandTitle)
                .lineLimit(1)
            Spacer()
        }
        .padding(.horizontal, 6)
        .frame(height: 52)
        .background(.controlFill(isHovered ? .row : .clear), in: .rect(cornerRadius: 26))
        .contentShape(.rect)
        .onHover { isHovered = $0 }
    }
}
