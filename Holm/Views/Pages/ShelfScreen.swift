import IslandCore
import SwiftUI

struct ShelfScreen: View {
    private static let rowHeight = 54.0
    private static let visibleRows = 4
    /// Half of the next one says that there are more.
    private static let rowsOfLongList = 4.5

    var model: IslandModel
    private var store: ShelfStore { model.shelf }

    var body: some View {
        if store.items.isEmpty {
            VStack(spacing: 12) {
                EmptyNote(title: "Nothing here yet", detail: "Drag files, links or text here to keep them at hand.")
                if model.screenshots.state != .on { ScreenshotOffer(model: model) }
            }
            .task { model.screenshots.checkAgain() }
        } else {
            VStack(spacing: 12) {
                ScrollViewReader { reader in
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(store.items, id: \.self) { item in
                                ShelfRow(item: item, isMissing: item.file.map(store.missing.contains) ?? false, store: store)
                                    .padding(.horizontal, 8)
                                    .frame(height: Self.rowHeight - 4)
                                    .smoked(in: .rect(cornerRadius: 18), 0.3)
                                    .padding(.vertical, 2)
                            }
                        }
                    }
                    .modifier(FadesAtEnd(isLong: store.items.count > Self.visibleRows))
                    .frame(height: min(Double(store.items.count), Self.rowsOfLongList) * Self.rowHeight)
                    // A new file comes last, which may be out of sight. Its row has to be there first.
                    .task(id: store.note) {
                        guard let note = store.note, note.isDone else { return }
                        try? await Task.sleep(for: .seconds(0.05))
                        withAnimation(IslandMotion.page) { reader.scrollTo(ShelfItem.file(note.file)) }
                    }
                }
                HStack(spacing: 8) {
                    TextButton(title: "Remove All", action: store.removeAll)
                    Spacer(minLength: 0)
                    TextButton(title: store.hasCopied ? "Copied" : "Copy All") {
                        Haptics.step()
                        store.copyAll()
                    }
                    .contentTransition(.opacity)
                    .animation(IslandMotion.control, value: store.hasCopied)
                    .disabled(!store.canCopy)
                    TextButton(title: "AirDrop", isMain: true, color: .islandShelf, action: store.sendWithAirDrop)
                        .disabled(store.available.isEmpty)
                }
            }
            .task {
                model.screenshots.checkAgain()
                // Only while the shelf is on screen.
                while !Task.isCancelled {
                    await store.checkFiles()
                    try? await Task.sleep(for: .seconds(2))
                }
            }
        }
    }
}

/// Asks once, where it belongs. macOS follows with its own question about the folder.
private struct ScreenshotOffer: View {
    var model: IslandModel

    var body: some View {
        if model.screenshots.state == .blocked {
            BlockedRow(text: "macOS keeps the folder closed", pane: .filesAndFolders)
        } else {
            TextButton(title: "Add New Screenshots", isMain: true, color: .islandShelf) { model.collectScreenshots(true) }
                .frame(maxWidth: .infinity)
        }
    }
}

private struct ShelfRow: View {
    var item: ShelfItem
    var isMissing: Bool
    var store: ShelfStore

    /// Only files have a preview.
    private var look: (() -> Void)? {
        guard let url = item.file, !isMissing else { return nil }
        return { store.preview(url) }
    }

    var body: some View {
        let preview = item.file.flatMap { store.previews[$0] }
        let note = item.file == nil || store.note?.file != item.file ? nil : store.note
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                ShelfPicture(item: item, preview: preview, size: 36)
                TextPair(
                    title: item.title, detail: isMissing ? "Moved or deleted" : note?.text ?? item.detail, spacing: 0,
                    // The end of a file name says what kind of file it is.
                    titleTruncation: item.file == nil ? .tail : .middle
                )
                .lineLimit(1)
                .contentTransition(.opacity)
                .animation(IslandMotion.control, value: note)
                Spacer(minLength: 0)
            }
            .opacity(isMissing ? 0.45 : 1)
            .contentShape(.rect)
            .overlay { if !isMissing { ShelfDragSource(item: item, preview: preview, onClick: look) } }
            .modifier(Previewable(isOn: look != nil) { look?() })
            .onHover { isHovered in
                guard let url = item.file, !isMissing else { return }
                if isHovered { store.hovered = url } else if store.hovered == url { store.hovered = nil }
            }
            .help(look == nil ? "" : "Space shows a preview")
            .accessibilityElement(children: .combine)
            switch item {
            case .file(let url):
                if !isMissing { CircleButton(title: "Show in Finder", symbol: "magnifyingglass", size: 32) { store.showInFinder(url) } }
            case .link(let url, _): CircleButton(title: "Open", symbol: "arrow.up.right", size: 32) { store.open(url) }
            case .text(let text): CopyButton { store.copy(text) }
            }
            CircleButton(title: "Remove from Shelf", symbol: "minus", size: 32) { store.remove(item) }
        }
    }
}

private struct Previewable: ViewModifier {
    var isOn: Bool
    var action: () -> Void

    func body(content: Content) -> some View {
        if isOn { content.keyboardReachable(in: .rect(cornerRadius: 14), action: action).accessibilityHint("Shows a preview") } else { content }
    }
}

/// Says for a moment that it worked.
private struct CopyButton: View {
    var action: () -> Void
    @State private var copies = 0
    @State private var isDone = false

    var body: some View {
        CircleButton(title: "Copy", symbol: isDone ? "checkmark" : "doc.on.doc", size: 32) {
            action()
            copies += 1
        }
        .animation(IslandMotion.control, value: isDone)
        .task(id: copies) {
            guard copies > 0 else { return }
            isDone = true
            try? await Task.sleep(for: .seconds(1.4))
            if !Task.isCancelled { isDone = false }
        }
    }
}
