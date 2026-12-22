import SwiftUI

struct ShelfScreen: View {
    private static let rowHeight = 54.0
    private static let visibleRows = 4

    var model: IslandModel
    private var store: ShelfStore { model.shelf }

    var body: some View {
        if store.files.isEmpty {
            VStack(spacing: 12) {
                VStack(spacing: 4) {
                    Text("Nothing here yet")
                        .font(.islandTitle)
                    Text("Drag files or folders here to keep them at hand.")
                        .font(.islandDetail)
                        .foregroundStyle(Color.islandSecondary)
                }
                .frame(maxWidth: .infinity, minHeight: 72)
                if model.screenshots.state != .on { ScreenshotOffer(model: model) }
            }
            .task { model.screenshots.checkAgain() }
        } else {
            VStack(spacing: 12) {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(store.files, id: \.self) { url in
                            ShelfRow(url: url, isMissing: store.missing.contains(url), store: store)
                                .padding(.horizontal, 8)
                                .frame(height: Self.rowHeight - 4)
                                .smoked(in: .rect(cornerRadius: 18), 0.3)
                                .padding(.vertical, 2)
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: Double(min(store.files.count, Self.visibleRows)) * Self.rowHeight)
                HStack(spacing: 8) {
                    Text("Originals stay put")
                        .lineLimit(1)
                        .font(.islandDetail)
                        .foregroundStyle(Color.islandSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .smoked(in: .capsule)
                    Spacer(minLength: 0)
                    TextButton(title: "Remove All", action: store.removeAll)
                    TextButton(title: "AirDrop", isMain: true, color: .islandShelf, action: store.sendWithAirDrop)
                        .disabled(store.available.isEmpty)
                }
            }
            .task {
                model.screenshots.checkAgain()
                // Only while the shelf is on screen.
                while !Task.isCancelled {
                    store.checkFiles()
                    try? await Task.sleep(for: .seconds(2))
                }
            }
        }
    }
}

/// A picture of what is inside, or the icon of the file.
struct FilePicture: View {
    var url: URL
    var preview: NSImage?
    var size: Double

    var body: some View {
        Group {
            if let preview {
                Image(nsImage: preview)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(.rect(cornerRadius: size * 0.25, style: .continuous))
            } else {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path(percentEncoded: false)))
                    .resizable()
                    .frame(width: size, height: size)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Asks once, where it belongs. macOS follows with its own question about the folder.
private struct ScreenshotOffer: View {
    var model: IslandModel

    var body: some View {
        if model.screenshots.state == .blocked {
            BlockedRow(text: "macOS keeps the folder closed", pane: "Privacy_FilesAndFolders")
        } else {
            TextButton(title: "Add New Screenshots", isMain: true, color: .islandShelf) { model.collectScreenshots(true) }
                .frame(maxWidth: .infinity)
        }
    }
}

/// Leads to the place where the user can change the answer.
struct BlockedRow: View {
    var text: String
    var pane: String

    var body: some View {
        HStack(spacing: 8) {
            Text(text)
                .font(.islandDetail)
                .foregroundStyle(Color.islandSecondary)
            Spacer(minLength: 0)
            TextButton(title: "Open Settings") {
                guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") else { return }
                NSWorkspace.shared.open(url)
            }
        }
    }
}

private struct ShelfRow: View {
    var url: URL
    var isMissing: Bool
    var store: ShelfStore

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                FilePicture(url: url, preview: store.previews[url], size: 36)
                VStack(alignment: .leading, spacing: 0) {
                    Text(url.lastPathComponent)
                        .font(.islandTitle)
                        .truncationMode(.middle)
                    Text(isMissing ? "Moved or deleted" : url.deletingLastPathComponent().lastPathComponent)
                        .font(.islandDetail)
                        .foregroundStyle(Color.islandSecondary)
                }
                .lineLimit(1)
                Spacer(minLength: 0)
            }
            .opacity(isMissing ? 0.45 : 1)
            .contentShape(.rect)
            .overlay { if !isMissing { FileDragSource(url: url, preview: store.previews[url]) } }
            .accessibilityElement(children: .combine)
            if !isMissing {
                CircleButton(title: "Show in Finder", symbol: "magnifyingglass", size: 32) { store.showInFinder(url) }
            }
            CircleButton(title: "Remove from Shelf", symbol: "minus", size: 32) { store.remove(url) }
        }
    }
}
