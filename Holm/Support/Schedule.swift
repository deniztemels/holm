/// Work that is still ahead. Asking for something new replaces what was planned before.
/// The clock behind it keeps counting while the Mac sleeps.
final class Schedule {
    private var task: Task<Void, Never>?

    func once(after seconds: Double, _ action: @escaping () -> Void) {
        task?.cancel()
        task = Task {
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            action()
        }
    }

    /// Does it now and then again and again. The tolerance lets macOS wake up for several things at once.
    func every(_ seconds: Double, tolerance: Double, _ action: @escaping () async -> Void) {
        task?.cancel()
        task = Task {
            while !Task.isCancelled {
                await action()
                try? await Task.sleep(for: .seconds(seconds), tolerance: .seconds(tolerance))
            }
        }
    }

    func cancel() { task?.cancel() }
}
