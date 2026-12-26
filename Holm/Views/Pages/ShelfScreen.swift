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
                    if store.present.count > 1 { ShelfStack(items: store.present, previews: store.previews) }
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

/// Everything on the shelf in one hand. The newest lies on top.
private struct ShelfStack: View {
    var items: [ShelfItem]
    var previews: [URL: NSImage]
    @State private var isHovered = false

    var body: some View {
        let top = Array(items.suffix(3))
        ZStack {
            ForEach(Array(top.enumerated()), id: \.element) { index, item in
                let place = Double(index) - Double(top.count - 1) / 2
                card(item)
                    // The stack opens a little like a hand of cards.
                    .rotationEffect(.degrees(place * (isHovered ? 13 : 7)))
                    .offset(x: place * (isHovered ? 14 : 9), y: abs(place) * 1.5)
            }
        }
        .frame(width: 58, height: 34)
        .contentShape(.rect)
        .animation(IslandMotion.reduceMotion ? nil : IslandMotion.control, value: isHovered)
        .overlay { ShelfDragSource(items: items, previews: previews) }
        .onHover { isHovered = $0 }
        .help("Drag everything out at once")
        .accessibilityElement()
        .accessibilityLabel("Drag \(ShelfItem.count(items)) out at once")
    }

    /// Nothing shines through, so that three of them stay three.
    @ViewBuilder private func card(_ item: ShelfItem) -> some View {
        if let url = item.file {
            FilePicture(url: url, preview: previews[url], size: 26)
        } else {
            Image(systemName: item.isLink ? "link" : "text.alignleft")
                .symbolRenderingMode(.monochrome)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 23, height: 23)
                .background(Color.islandShelf, in: .rect(cornerRadius: 6, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(.black.opacity(0.55), lineWidth: 1) }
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
            .overlay { if !isMissing { ShelfDragSource(items: [item], previews: store.previews, onClick: look) } }
            .modifier(Previewable(isOn: look != nil) { look?() })
            .onHover { isHovered in
                if case .text(let text) = item { store.hoveredText = isHovered ? text : nil }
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
