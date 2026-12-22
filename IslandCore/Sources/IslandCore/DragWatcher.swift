/// Recognizes a file drag that starts in another app. The drag pasteboard keeps its content after a drag ends,
/// so only a change since the last mouse press counts.
public struct DragWatcher: Equatable, Sendable {
    private var countAtPress: Int?

    public init() {}

    public mutating func mousePressed(changeCount: Int) { countAtPress = changeCount }

    public mutating func mouseReleased(changeCount: Int) { countAtPress = changeCount }

    /// Asks for the files last, because every drag of a window or a selection comes through here.
    public func isDraggingFiles(changeCount: Int, hasFiles: @autoclosure () -> Bool) -> Bool {
        guard let countAtPress else { return false }
        return changeCount != countAtPress && hasFiles()
    }
}
