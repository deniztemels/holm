import Foundation

extension NotificationCenter {
    /// Calls back for every message with this name, as long as the app runs or until the task is cancelled.
    @discardableResult
    func listen(for name: Notification.Name, _ action: @escaping () async -> Void) -> Task<Void, Never> {
        let messages = notifications(named: name).map { _ in () }
        return Task { for await _ in messages { await action() } }
    }
}
