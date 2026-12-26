import AppKit
import IslandCore
import SwiftUI

/// The time of a stopwatch, fifteen times a second. Hundredths are what makes it one, but nobody can read them faster than this.
///
/// Drawn by a layer of its own. SwiftUI would look through the whole island for every step, which took an eighth of a core.
struct RunningDigits: NSViewRepresentable {
    static let size = 46.0
    static let height = 58.0

    var watch: Stopwatch?
    var color: Color

    func makeNSView(context: Context) -> RunningDigitsView { RunningDigitsView() }

    func updateNSView(_ view: RunningDigitsView, context: Context) { view.show(watch, NSColor(color)) }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: RunningDigitsView, context: Context) -> CGSize? {
        CGSize(width: min(nsView.neededWidth, proposal.width ?? .infinity), height: Self.height)
    }

    static func text(_ seconds: TimeInterval) -> String {
        // Dates are not exact enough for a round number to stay one.
        let hundredths = Int(seconds * 100 + 0.001), whole = hundredths / 100
        let rest = String(format: "%02d.%02d", whole % 60, hundredths % 100)
        return whole < 3600 ? "\(whole / 60):\(rest)" : String(format: "%d:%02d:%02d", whole / 3600, whole / 60 % 60, whole % 60)
    }
}

final class RunningDigitsView: NSView {
    private static let rate = 15.0

    private let digits = CATextLayer()
    private var watch: Stopwatch?
    private var color = NSColor.white
    private var timer: Timer?
    private var shown = ""

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        // Nothing eases, because the next step is there before that.
        digits.actions = ["contents": NSNull(), "bounds": NSNull(), "position": NSNull()]
        digits.alignmentMode = .right
        layer?.addSublayer(digits)
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    // Asked for only when somebody listens.
    override func accessibilityValue() -> Any? { RunningDigits.text(elapsed) }

    private var elapsed: TimeInterval { watch?.elapsed(at: .now) ?? 0 }

    /// As wide as eights in the same places, so nothing moves while it counts.
    var neededWidth: Double {
        let widest = String(RunningDigits.text(elapsed).map { $0.isNumber ? "8" : $0 })
        return ceil(string(widest, size: RunningDigits.size).size().width)
    }

    func show(_ watch: Stopwatch?, _ color: NSColor) {
        self.watch = watch
        self.color = color
        shown = ""
        step()
        run()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        run()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        digits.contentsScale = window?.backingScaleFactor ?? 2
    }

    override func layout() {
        super.layout()
        digits.contentsScale = window?.backingScaleFactor ?? 2
        shown = ""
        step()
    }

    private func run() {
        let isNeeded = window != nil && watch.map { !$0.isPaused } == true
        guard isNeeded != (timer != nil) else { return }
        timer?.invalidate()
        timer = nil
        guard isNeeded else { return }
        let timer = Timer(timeInterval: 1 / Self.rate, repeats: true) { [weak self] timer in
            guard let self else { return timer.invalidate() }
            MainActor.assumeIsolated { self.step() }
        }
        timer.tolerance = 0.01
        // Goes on while a menu is open.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func step() {
        let text = RunningDigits.text(elapsed)
        guard text != shown, bounds.width > 0 else { return }
        // An hour more needs another place.
        if text.count != shown.count, !shown.isEmpty { invalidateIntrinsicContentSize() }
        shown = text
        let needed = neededWidth, size = RunningDigits.size * min(1, bounds.width / max(needed, 1))
        let string = string(text, size: size), height = ceil(string.size().height)
        digits.string = string
        digits.frame = CGRect(x: 0, y: (bounds.height - height) / 2, width: bounds.width, height: height)
    }

    private func string(_ text: String, size: Double) -> NSAttributedString {
        NSAttributedString(string: text, attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: .light), .foregroundColor: color, .kern: -0.5])
    }
}
