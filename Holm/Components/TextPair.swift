import SwiftUI

/// A title and one quiet line below it.
struct TextPair: View {
    var title: String
    var detail: String
    var spacing = 1.0
    var titleTruncation = Text.TruncationMode.tail

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            Text(title)
                .font(.islandTitle)
                .truncationMode(titleTruncation)
            if !detail.isEmpty {
                Text(detail)
                    .font(.islandDetail)
                    .foregroundStyle(Color.islandSecondary)
            }
        }
    }
}

/// What an empty page says about itself.
struct EmptyNote: View {
    var title: String
    var detail: String

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.islandTitle)
            Text(detail)
                .font(.islandDetail)
                .foregroundStyle(Color.islandSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 72)
    }
}
