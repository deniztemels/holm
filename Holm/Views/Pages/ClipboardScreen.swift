import IslandCore
import SwiftUI

/// The last copies, the pinned ones first. A click copies one again, and typing searches.
struct ClipboardScreen: View {
    private static let rowHeight = 54.0
    private static let visibleRows = 5
    /// Half of the next one says that there are more.
    private static let rowsOfLongList = 5.5

    var model: IslandModel
    private var store: ClipboardStore { model.clipboard }

    private func hint(for items: [ClipboardItem]) -> String {
        if !store.query.isEmpty { return items.isEmpty ? "Esc shows everything" : "Return copies the first one" }
        return store.history.all.count > Self.visibleRows ? "Type to search" : "Click to copy again"
    }

    var body: some View {
        let items = store.found
        if store.history.all.isEmpty {
            VStack(spacing: 12) {
                if store.state == .on {
                    EmptyNote(title: "Nothing copied yet", detail: "Your next copies turn up here.")
                } else {
                    EmptyNote(
                        title: "Find what you copied before",
                        detail: "The last 20 copies stay here until Holm quits. Passwords from password managers stay out."
                    )
                }
                switch store.state {
                case .off: TextButton(title: "Turn On", isMain: true, color: .islandClipboard) { model.keepClipboard(true) }
                case .blocked: BlockedRow(text: "macOS would ask for every copy", pane: .pasteboard)
                case .on: EmptyView()
                }
            }
            .task { store.checkAgain() }
        } else {
            VStack(spacing: 12) {
                if !store.query.isEmpty {
                    SearchLine(query: store.query, clear: { store.endSearch() })
                        .transition(.blurReplace)
                }
                if items.isEmpty {
                    Text("Nothing found")
                        .font(.islandTitle)
                        .foregroundStyle(Color.islandSecondary)
                        .frame(maxWidth: .infinity, minHeight: Self.rowHeight)
                        .transition(.blurReplace)
                }
                ScrollView {
                    ClipboardRows(items: items, store: store, height: Self.rowHeight)
                }
                .modifier(FadesAtEnd(isLong: items.count > Self.visibleRows))
                .frame(height: min(Double(items.count), Self.rowsOfLongList) * Self.rowHeight)
                HStack(spacing: 8) {
                    Text(hint(for: items))
                        .font(.islandDetail)
                        .foregroundStyle(Color.islandSecondary)
                        .lineLimit(1)
                        .contentTransition(.opacity)
                    Spacer(minLength: 0)
                    // The pinned ones are still here after the rest was turned off.
                    if store.state != .on {
                        TextButton(title: "Turn On", isMain: true, color: .islandClipboard) { model.keepClipboard(true) }
                    } else if !store.history.items.isEmpty, store.query.isEmpty {
                        // Quiet, because nobody comes here for it.
                        GlyphButton(title: "Remove All", symbol: "trash", glyph: 14, size: 30, action: store.removeAll)
                            .foregroundStyle(Color.islandSecondary)
                    }
                }
                // As tall with the small button as with a large one.
                .frame(minHeight: 30)
            }
            .animation(IslandMotion.page, value: store.query.isEmpty)
            .animation(IslandMotion.page, value: items.isEmpty)
            // The next visit starts with everything.
            .onDisappear { store.endSearch() }
        }
    }
}

/// All rows, and not a lazy stack, which would build them while the list is moving. But the first ones come alone,
/// because building all of them would hold up the way to this page. The others follow one by one, before anybody can get there.
private struct ClipboardRows: View {
    private static let atOnce = 8

    var items: [ClipboardItem]
    var store: ClipboardStore
    var height: Double
    @State private var built = Self.atOnce

    var body: some View {
        VStack(spacing: 0) {
            ForEach(items.prefix(built)) { item in
                ClipboardRow(item: item, preview: store.previews[item.id], isCopied: store.copied == item.id, isPinned: store.history.isPinned(item.id)) {
                    Haptics.step()
                    store.copy(item.id)
                } pin: {
                    Haptics.step()
                    store.togglePin(item)
                } remove: { store.remove(item) } hover: { isHovered in
                    if isHovered { store.hovered = item } else if store.hovered?.id == item.id { store.hovered = nil }
                }
                .equatable()
                .frame(height: height - 4)
                .padding(.vertical, 2)
            }
            Color.clear
                .frame(height: Double(max(items.count - built, 0)) * height)
        }
        .animation(IslandMotion.page, value: items.map(\.id))
        .task {
            // The island opens first.
            try? await Task.sleep(for: .seconds(0.3))
            while !Task.isCancelled, built < items.count {
                built += 1
                try? await Task.sleep(for: .seconds(1.0 / 60))
            }
            // Whatever comes later has its row at once.
            if !Task.isCancelled { built = .max }
        }
    }
}

/// What is typed, without a box around it. The field only turns up with the first letter.
private struct SearchLine: View {
    var query: String
    var clear: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.islandClipboard)
                .frame(width: 36)
            HStack(spacing: 2) {
                Text(query)
                    .font(.islandHeadline)
                    .lineLimit(1)
                    // The end is what is being typed.
                    .truncationMode(.head)
                Capsule()
                    .fill(Color.islandClipboard)
                    .frame(width: 2, height: 20)
            }
            Spacer(minLength: 0)
            CircleButton(title: "Clear", symbol: "xmark", size: 28, action: clear)
        }
        .padding(.leading, 8)
        .padding(.trailing, 8)
        .frame(height: 32)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Search")
        .accessibilityValue(query)
    }
}

/// Only drawn again when something about it changed, and not because of its neighbors.
private struct ClipboardRow: View, Equatable {
    var item: ClipboardItem
    var preview: NSImage?
    var isCopied: Bool
    var isPinned: Bool
    var copy: () -> Void
    var pin: () -> Void
    var remove: () -> Void
    var hover: (Bool) -> Void
    @State private var isHovered = false

    nonisolated static func == (one: Self, other: Self) -> Bool {
        // The content of a copy never changes, but it may come again from another app.
        one.item.id == other.item.id && one.item.source == other.item.source && one.item.app == other.item.app && one.preview === other.preview
            && one.isCopied == other.isCopied && one.isPinned == other.isPinned
    }

    var body: some View {
        Button(action: copy) {
            HStack(spacing: 10) {
                picture
                    .frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 0) {
                    Text(item.line)
                        .font(.islandTitle)
                    if let source = item.source {
                        Text(isCopied ? "Copied" : source)
                            .font(.islandDetail)
                            .foregroundStyle(isCopied ? Color.islandClipboard : .islandSecondary)
                            .contentTransition(.opacity)
                    }
                }
                .lineLimit(1)
                // Room for the two buttons.
                Spacer(minLength: 74)
            }
            .padding(.horizontal, 8)
            .frame(maxHeight: .infinity)
            // Only under the pointer. Panes for all of them stood out on the glass and were lost on the black.
            .background(.controlFill(isHovered ? .control : .clear), in: .rect(cornerRadius: 18))
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .overlay(alignment: .trailing) {
            // Beside the button and not in it, so a click on it never copies.
            HStack(spacing: 6) {
                CircleButton(title: "Remove", symbol: "minus", size: 32, action: remove)
                    .opacity(isHovered ? 1 : 0)
                PinButton(isPinned: isPinned, isRowHovered: isHovered, action: pin)
            }
            .padding(.trailing, 8)
        }
        .tracksHover($isHovered)
        .onChange(of: isHovered) { hover(isHovered) }
        .onDisappear { hover(false) }
        .animation(IslandMotion.control, value: isCopied)
        .keyboardReachable(in: .rect(cornerRadius: 18), action: copy)
        .accessibilityHint("Copies it again")
    }

    @ViewBuilder private var picture: some View {
        if isCopied {
            RowSymbol(symbol: "checkmark", tint: .islandClipboard, size: 36)
                .transition(.blurReplace)
        } else if let preview {
            Image(nsImage: preview)
                .resizable()
                .scaledToFill()
                .frame(width: 36, height: 36)
                .clipShape(.rect(cornerRadius: 9, style: .continuous))
                .transition(.blurReplace)
        } else if case .files(let urls) = item.content, let url = urls.first {
            FilePicture(url: url, size: 36)
        } else if let color = item.color {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color(color))
                // A black one would be a hole.
                .strokeBorder(.white.opacity(0.3), lineWidth: 0.75)
                .padding(2)
                .accessibilityHidden(true)
                .transition(.blurReplace)
        } else if let icon = item.app.flatMap(AppIcon.image) {
            Image(nsImage: icon)
                .resizable()
                .frame(width: 36, height: 36)
                .accessibilityHidden(true)
                .transition(.blurReplace)
        } else {
            RowSymbol(symbol: symbol, size: 36)
                .transition(.blurReplace)
        }
    }

    private var symbol: String {
        switch item.content {
        case .text: "text.alignleft"
        case .link: "link"
        case .files: "doc.fill"
        case .image: "photo"
        }
    }
}

/// A pinned copy keeps its pin in sight. For the others it turns up under the pointer.
private struct PinButton: View {
    var isPinned: Bool
    var isRowHovered: Bool
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Label(isPinned ? "Unpin" : "Pin", systemImage: isPinned && isHovered ? "pin.slash.fill" : isPinned ? "pin.fill" : "pin")
                .labelStyle(.iconOnly)
                .symbolRenderingMode(.monochrome)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(isPinned ? AnyShapeStyle(Color.islandClipboard) : AnyShapeStyle(.primary))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 32, height: 32)
                .background(.controlFill(isRowHovered ? isHovered ? .hovered : .control : .clear), in: .circle)
        }
        .buttonStyle(PressableButtonStyle())
        .opacity(isPinned || isRowHovered ? 1 : 0)
        .tracksHover($isHovered)
        .animation(IslandMotion.control, value: isPinned)
        .help(isPinned ? "Unpin" : "Pin")
        .keyboardReachable(in: .circle, action: action)
    }
}
