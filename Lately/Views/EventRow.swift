import SwiftUI

struct EventRow<Leading: View, Trailing: View>: View {
    var title: String
    var subtitle: String
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: 12) {
            leading
                .frame(width: 42, height: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            trailing
        }
        .padding(.leading, 11)
        .padding(.trailing, 18)
        .frame(height: 64)
    }
}
