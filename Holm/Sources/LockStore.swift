import Foundation

/// Hears when the screen is locked and unlocked. macOS tells every app, without a permission.
final class LockStore {
    var onChange: ((_ isLocked: Bool) -> Void)?
    private let isLive: Bool

    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    func start() {
        guard isLive else { return }
        // The names are not documented. Without them only the small lock is missing.
        DistributedNotificationCenter.default().listen(for: .init("com.apple.screenIsLocked")) { [weak self] in self?.onChange?(true) }
        DistributedNotificationCenter.default().listen(for: .init("com.apple.screenIsUnlocked")) { [weak self] in self?.onChange?(false) }
    }
}
