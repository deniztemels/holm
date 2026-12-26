import AppKit
import IslandCore
import QuartzCore

final class WaveformLayerView: NSView {
    private let bars = Waveform.start.map { _ in CALayer() }
    private var isPlaying = false
    private var tint: NSColor?
    private var isAnimated = false
    /// The real sound moves the bars and not the animation.
    private var isFollowing = false
    /// Bars and color ease into a change. Only a new size takes effect at once.
    private var eases = false
    private static let settling = 0.35

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        bars.forEach { layer?.addSublayer($0) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsLayout = true
    }

    func update(isPlaying: Bool, color: NSColor?, isAnimated: Bool) {
        guard isPlaying != self.isPlaying || isAnimated != self.isAnimated || color != tint else { return }
        eases = window != nil && (isAnimated || self.isAnimated)
        let hasNewMotion = isPlaying != self.isPlaying || isAnimated != self.isAnimated
        tint = color
        guard hasNewMotion else {
            // The bars go on dancing while their color changes.
            recolor()
            eases = false
            return
        }
        self.isPlaying = isPlaying
        self.isAnimated = isAnimated
        if !isAnimated { isFollowing = false }
        needsLayout = true
        listen()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        listen()
    }

    private func listen() {
        if isAnimated, window != nil { SoundLevels.shared.add(self) } else { SoundLevels.shared.remove(self) }
    }

    /// Shows how loud the parts of the sound are. Without heights the bars go back to dancing on their own.
    func follow(_ heights: [Double]?) {
        guard isAnimated, let heights, heights.count == bars.count else {
            guard isFollowing else { return }
            isFollowing = false
            eases = window != nil
            needsLayout = true
            return
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let scale = window?.backingScaleFactor ?? 2
        for (bar, height) in zip(bars, heights) {
            if !isFollowing { bar.removeAllAnimations() }
            // A change that is smaller than a pixel would only cost something.
            let height = max((height * bounds.height * scale).rounded() / scale, bar.bounds.width)
            if height != bar.bounds.height { bar.bounds.size.height = height }
        }
        isFollowing = true
        CATransaction.commit()
    }

    override func layout() {
        super.layout()
        let barWidth = bounds.width / Double(bars.count * 2 - 1)
        recolor()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // One beginning for all bars, so their steps fall together and the screen changes only once for all of them.
        let beginning = CACurrentMediaTime() + Self.settling
        for (index, bar) in bars.enumerated() {
            let current = bar.presentation()?.bounds.height ?? bar.bounds.height
            let resting = isFollowing ? min(current, bounds.height) : isPlaying ? bounds.height * Waveform.start[index] : barWidth
            bar.cornerRadius = barWidth / 2
            bar.position = CGPoint(x: (Double(index * 2) + 0.5) * barWidth, y: bounds.midY)
            bar.bounds = CGRect(x: 0, y: 0, width: barWidth, height: resting)
            bar.removeAnimation(forKey: "wave")
            bar.removeAnimation(forKey: "settle")
            if eases {
                let settle = CABasicAnimation(keyPath: "bounds.size.height")
                settle.fromValue = current
                settle.toValue = resting
                settle.duration = Self.settling
                settle.timingFunction = CAMediaTimingFunction(name: .easeOut)
                bar.add(settle, forKey: "settle")
            }
            if isAnimated, !isFollowing {
                let wave = animation(of: Waveform.rounds[index])
                if eases { wave.beginTime = bar.convertTime(beginning, from: nil) }
                bar.add(wave, forKey: "wave")
            }
        }
        CATransaction.commit()
        eases = false
    }

    private func recolor() {
        var color: CGColor?
        effectiveAppearance.performAsCurrentDrawingAppearance { color = (tint ?? .labelColor).cgColor }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for bar in bars where bar.backgroundColor != color {
            if eases {
                let fade = CABasicAnimation(keyPath: "backgroundColor")
                fade.fromValue = bar.presentation()?.backgroundColor ?? bar.backgroundColor
                fade.toValue = color
                fade.duration = 0.5
                bar.add(fade, forKey: "color")
            }
            bar.backgroundColor = color
        }
        CATransaction.commit()
    }

    private func animation(of round: [Double]) -> CAAnimation {
        let animation = CAKeyframeAnimation(keyPath: "bounds.size.height")
        animation.values = round.map { $0 * bounds.height }
        animation.duration = Double(round.count) / Waveform.rate
        // Real steps. The frame rate that an animation may ask for changes nothing on a display with sixty frames.
        animation.calculationMode = .discrete
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        return animation
    }
}
