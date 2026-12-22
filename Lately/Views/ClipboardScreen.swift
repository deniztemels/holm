import IslandCore
import SwiftUI

/// The last copies. A click copies one again.
struct ClipboardScreen: View {
    private static let rowHeight = 54.0
    private static let visibleRows = 5

    var model: IslandModel
    private var store: ClipboardStore { model.clipboard }

    var body: some View {
        let items = store.history.items
        if items.isEmpty {
            VStack(spacing: 12) {
                VStack(spacing: 4) {
                    Text(store.state == .on ? "Nothing copied yet" : "Find what you copied before")
                        .font(.islandTitle)
                    Text(store.state == .on ? "Your next copies turn up here." : "The last 20 copies stay here until Lately quits. Passwords from password managers stay out.")
                        .font(.islandDetail)
                        .foregroundStyle(Color.islandSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 72)
                switch store.state {
                case .off: TextButton(title: "Turn On", isMain: true, color: .islandClipboard) { model.keepClipboard(true) }
                case .blocked: BlockedRow(text: "macOS would ask for every copy", pane: "Privacy_Pasteboard")
                case .on: EmptyView()
                }
            }
            .task { store.checkAgain() }
        } else {
            VStack(spacing: 12) {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(items) { item in
                            ClipboardRow(item: item, preview: store.previews[item.id], isCopied: store.copied == item.id) {
                                Haptics.step()
                                store.copy(item)
                            } remove: { store.remove(item) }
                            .frame(height: Self.rowHeight - 4)
                            .padding(.vertical, 2)
                        }
                    }
                    .animation(IslandMotion.page, value: items.map(\.id))
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: Double(min(items.count, Self.visibleRows)) * Self.rowHeight)
                HStack(spacing: 8) {
                    Text("Click to copy again")
                        .lineLimit(1)
                        .font(.islandDetail)
                        .foregroundStyle(Color.islandSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .smoked(in: .capsule)
                    Spacer(minLength: 0)
                    TextButton(title: "Remove All", action: store.removeAll)
                }
            }
        }
    }
}

private struct ClipboardRow: View {
    var item: ClipboardItem
    var preview: NSImage?
    var isCopied: Bool
    var copy: () -> Void
    var remove: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: copy) {
            HStack(spacing: 10) {
                picture
                    .frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .font(.islandTitle)
                    if let source = item.source {
                        Text(isCopied ? "Copied" : source)
                            .font(.islandDetail)
                            .foregroundStyle(isCopied ? Color.islandClipboard : .islandSecondary)
                            .contentTransition(.opacity)
                    }
                }
                .lineLimit(1)
                Spacer(minLength: 32)
            }
            .padding(.horizontal, 8)
            .frame(maxHeight: .infinity)
            .smoked(in: .rect(cornerRadius: 18), 0.3)
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .overlay(alignment: .trailing) {
            // Beside the button and not in it, so a click on it never copies.
            CircleButton(title: "Remove", symbol: "minus", size: 32, action: remove)
                .padding(.trailing, 8)
                .opacity(isHovered ? 1 : 0)
        }
        .onHover { hovering in withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering } }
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
        } else {
            RowSymbol(symbol: symbol, tint: .islandClipboard, size: 36)
                .transition(.blurReplace)
        }
    }

    private var title: String {
        switch item.content {
        // A long text is cut anyway, and laying all of it out would be slow.
        case .text(let text): String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120)).replacing(/\s+/, with: " ")
        case .link(let link): String(link.trimmingPrefix(/https?:\/\/(www\.)?/).prefix(120))
        case .files(let urls): urls.count == 1 ? urls[0].lastPathComponent : "\(urls.count) files"
        case .image: "Image"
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
