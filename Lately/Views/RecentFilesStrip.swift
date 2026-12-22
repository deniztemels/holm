import SwiftUI

struct RecentFilesStrip: View {
    var body: some View {
        HStack(spacing: 10) {
            ForEach(MockData.files) { file in
                VStack(spacing: 5) {
                    Image(systemName: file.symbol)
                        .font(.title2)
                        .foregroundStyle(file.color)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(.white.opacity(0.1), in: .rect(cornerRadius: 14))
                        .accessibilityHidden(true)
                    Text(file.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
        }
    }
}
