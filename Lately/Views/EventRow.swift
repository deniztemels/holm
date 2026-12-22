import SwiftUI

struct EventRow<Leading: View, Trailing: View>: View {
    var title: String
    var subtitle: String
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: 10) {
            leading
                .frame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.islandTitle)
                Text(subtitle)
                    .font(.islandDetail)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            trailing
        }
        .padding(.leading, 12)
        .padding(.trailing, 18)
        .frame(maxHeight: .infinity)
    }
}
