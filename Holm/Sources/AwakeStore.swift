import Foundation
import IOKit.pwr_mgt
import IslandCore

/// Keeps the Mac and its display awake for a while. macOS drops the request by itself if Holm quits.
@Observable
final class AwakeStore {
    private(set) var span: AwakeSpan?
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    @ObservationIgnored private var assertion: IOPMAssertionID?
    private let end = Schedule()
    @ObservationIgnored private let isLive: Bool

    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    func start(_ span: AwakeSpan) {
        stop()
        guard !isLive || request(for: span.duration) else { return }
        self.span = span
        onChange?([span.activity(from: .now)])
        if let duration = span.duration { end.once(after: duration) { [weak self] in self?.stop() } }
    }

    func stop() {
        end.cancel()
        if let assertion { IOPMAssertionRelease(assertion) }
        assertion = nil
        guard span != nil else { return }
        span = nil
        onChange?([])
    }

    private func request(for duration: TimeInterval?) -> Bool {
        var id = IOPMAssertionID(0)
        // macOS also counts the time itself, so nothing stays on if Holm hangs. Zero means without an end.
        let result = IOPMAssertionCreateWithDescription(
            kIOPMAssertPreventUserIdleDisplaySleep as CFString, "Holm keeps the Mac awake" as CFString, nil, nil, nil,
            duration ?? 0, kIOPMAssertionTimeoutActionRelease as CFString, &id
        )
        guard result == kIOReturnSuccess else { return false }
        assertion = id
        return true
    }
}
