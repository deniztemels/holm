import IslandCore

/// What the keyboard does in the open island, and the line for a new reminder or timer.
extension IslandModel {
    /// Letters nobody else wanted. They search the clipboard, and everywhere else they begin a reminder or a timer.
    func type(_ text: String) -> Bool {
        if ShelfPreview.shared.press(text) { return true }
        if isOpen, screen == .shelf, text == " ", let file = shelf.hovered {
            shelf.preview(file)
            return true
        }
        if isOpen, screen == .quickEntry {
            if text == "\r" {
                addEntry()
                return true
            }
            // Nothing left to delete, so the line goes away.
            if text == "\u{7F}", quickEntry.text.isEmpty {
                open(page)
                return true
            }
            dictation.cancel()
            return quickEntry.type(text)
        }
        guard isOpen, screen == .clipboard else { return beginEntry(with: text) }
        if text == "\r", !clipboard.query.isEmpty, let first = clipboard.found.first {
            clipboard.copy(first)
            return true
        }
        return clipboard.type(text)
    }

    /// Command-C copies what lies on the shelf.
    func copyPage() -> Bool {
        guard isOpen, screen == .shelf, shelf.canCopy else { return false }
        Haptics.step()
        shelf.copyAll()
        return true
    }

    /// Escape first closes a preview or ends a search, and only then closes the island.
    func cancel() {
        if ShelfPreview.shared.close() { return }
        if isOpen, screen == .clipboard, clipboard.endSearch() { return }
        if isOpen, screen == .calendar, calendar.leaveDetail() { return }
        // One step back, unless it is already saved.
        if isOpen, screen == .quickEntry, quickEntry.state != .done { return open(page) }
        close()
    }

    /// The first letter opens the line. A space or Return belongs to somebody else.
    private func beginEntry(with text: String) -> Bool {
        guard isOpen, screen.isPage, text.first?.isLetter == true || text.first?.isNumber == true else { return false }
        open(.quickEntry)
        return quickEntry.type(text)
    }

    func canAdd(_ entry: QuickEntry?) -> Bool {
        guard quickEntry.state == .typing else { return false }
        switch entry?.meaning {
        case .timer, .reminder: return true
        default: return false
        }
    }

    /// Listens for a reminder or a timer, or stops doing so.
    func speakEntry() {
        guard !dictation.isOn else { return dictation.finish() }
        Haptics.step()
        if !isOpen || screen != .quickEntry { open(.quickEntry) }
        Task {
            let isAllowed = await dictation.askAccess()
            // The question of macOS closes the island.
            if !isOpen || screen != .quickEntry { open(.quickEntry) }
            guard isAllowed else { return }
            quickEntry.clear()
            dictation.start()
        }
    }

    func addEntry() {
        dictation.cancel()
        // Return tries again after a failure.
        if quickEntry.state == .failed { quickEntry.change(to: .typing) }
        guard let entry = quickEntry.entry, canAdd(entry) else { return }
        if case .timer(let minutes) = entry.meaning {
            Haptics.step()
            timer.start(minutes: minutes)
            // The closed island shows it at once, which says more than a check mark.
            return close()
        }
        guard case .reminder(let title, let due, let hasTime) = entry.meaning else { return }
        quickEntry.change(to: .saving)
        let text = quickEntry.text
        Task {
            // The question of macOS closes the island. The answer brings the line back.
            let isAllowed = await reminders.askAccess()
            let isSaved = isAllowed ? await reminders.add(title, due: due, hasTime: hasTime) : false
            finishEntry(text, isSaved: isSaved)
        }
    }

    private func finishEntry(_ text: String, isSaved: Bool) {
        // Somebody typed something else in the meantime.
        guard !isOpen || screen != .quickEntry || quickEntry.text == text else { return }
        if !isOpen || screen != .quickEntry { open(.quickEntry) }
        quickEntry.restore(text, isSaved ? .done : .failed)
        guard isSaved else { return }
        Haptics.step()
        endOfEntry.once(after: 1.3) { [weak self] in
            guard let self, isOpen, screen == .quickEntry, quickEntry.state == .done else { return }
            close()
        }
    }
}
