import ServiceManagement

/// Opening at login. macOS owns the state, so it is read again whenever Settings appears.
@Observable
final class LoginItem {
    private(set) var isOn = false
    private(set) var note: String?

    func refresh() {
        let status = SMAppService.mainApp.status
        isOn = status == .enabled || status == .requiresApproval
        note = status == .requiresApproval ? "Allow Lately in System Settings › General › Login Items." : nil
    }

    /// Only called from the switch in Settings.
    func set(_ isOn: Bool) {
        do {
            if isOn { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            refresh()
        } catch {
            refresh()
            note = error.localizedDescription
        }
    }
}
