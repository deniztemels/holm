import SwiftUI

struct DetailRow: View {
    var item: DetailItem
    var isSelected = false

    var body: some View {
        HStack(spacing: 10) {
            IconBadge(symbol: item.symbol, color: item.color)
                .frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title)
                    .font(.islandTitle)
                Text(item.subtitle)
                    .font(.islandDetail)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer()
            if let value = item.value {
                Text(value, format: .percent)
                    .font(.islandBody)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.islandBody)
                    .transition(.blurReplace)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 40)
        .background(.primary.opacity(isSelected ? 0.1 : 0), in: .rect(cornerRadius: 13))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
