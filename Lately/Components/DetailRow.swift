import SwiftUI

struct DetailItem {
    var title: String
    var subtitle: String
    var symbol: String
}

struct DetailRow: View {
    var item: DetailItem
    var isSelected = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: item.symbol)
                .font(.system(size: 14, weight: .medium))
                .frame(width: 28, height: 28)
                .background(.controlFill(.control), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title)
                    .font(.islandTitle)
                Text(item.subtitle)
                    .font(.islandDetail)
                    .foregroundStyle(.secondary)
            }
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
        .background(.controlFill(isSelected ? .control : .clear), in: .rect(cornerRadius: 13))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
