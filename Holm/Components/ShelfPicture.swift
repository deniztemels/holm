import IslandCore
import SwiftUI

/// What stands for something on the shelf: a file by its icon or its content, the others by a symbol.
struct ShelfPicture: View {
    var item: ShelfItem
    var preview: NSImage?
    var size: Double

    var body: some View {
        switch item {
        case .file(let url): FilePicture(url: url, preview: preview, size: size)
        case .link: RowSymbol(symbol: "link", tint: .islandShelf, size: size)
        case .text: RowSymbol(symbol: "text.alignleft", tint: .islandShelf, size: size)
        }
    }
}
