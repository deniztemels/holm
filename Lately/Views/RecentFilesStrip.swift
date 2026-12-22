import SwiftUI

struct RecentFilesStrip: View {
    var model: IslandModel

    var body: some View {
        Button(action: showDetail) {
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
        .buttonStyle(PressableButtonStyle())
    }

    private func showDetail() { model.show(.files) }
}
