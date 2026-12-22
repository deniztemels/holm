import SwiftUI

struct DetailRow: View {
    var title: String
    var symbol: String
    var isSelected = false
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 10) {
            RowSymbol(symbol: symbol)
            Text(title)
                .font(.islandTitle)
                .lineLimit(1)
            Spacer()
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.islandBody)
                    .transition(.blurReplace)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 40)
        .background(.controlFill(isSelected ? .control : isHovered ? .row : .clear), in: .rect(cornerRadius: 13))
        .contentShape(.rect)
        .onHover { isHovered = $0 }
    }
}
