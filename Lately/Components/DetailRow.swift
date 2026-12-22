import SwiftUI

struct DetailRow: View {
    var item: DetailItem
    var isSelected = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.symbol)
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(item.color.gradient, in: .rect(cornerRadius: 10))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title)
                    .font(.headline)
                Text(item.subtitle)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer()
            if let value = item.value {
                Text(value, format: .percent)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            if isSelected {
                Image(systemName: "checkmark")
                    .bold()
                    .transition(.blurReplace)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 48)
        .background(.white.opacity(isSelected ? 0.12 : 0), in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
