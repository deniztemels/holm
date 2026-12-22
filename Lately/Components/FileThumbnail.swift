import QuickLookThumbnailing
import SwiftUI

/// A small picture of what is in the file, or its icon while there is none.
struct FileThumbnail: View {
    var url: URL
    var size: Double
    @State private var picture: NSImage?

    var body: some View {
        ZStack {
            if let picture {
                Image(nsImage: picture)
                    .resizable()
                    .scaledToFit()
                    .clipShape(.rect(cornerRadius: size * 0.14, style: .continuous))
                    .shadow(color: .black.opacity(0.4), radius: 2, y: 1)
                    .transition(.opacity)
            } else {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path(percentEncoded: false)))
                    .resizable()
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
        .task(id: url) { await load() }
    }

    private func load() async {
        let request = QLThumbnailGenerator.Request(
            fileAt: url, size: CGSize(width: size, height: size), scale: 2, representationTypes: .thumbnail
        )
        // Folders and apps have no content to show, and keep their icon.
        let result = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request)
        guard !Task.isCancelled else { return }
        withAnimation(IslandMotion.contentIn) { picture = result?.nsImage }
    }
}
