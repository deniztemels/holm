import AppKit
import QuartzCore

final class WaveformLayerView: NSView {
    private static let patterns: [[Double]] = [
        [0.35, 0.9, 0.5, 0.75, 0.35],
        [0.8, 0.4, 1, 0.55, 0.8],
        [0.5, 1, 0.3, 0.85, 0.5],
        [0.95, 0.5, 0.75, 0.35, 0.95],
        [0.4, 0.7, 0.45, 0.9, 0.4]
    ]
    private let bars = patterns.map { _ in CALayer() }
    private var isPlaying = false
    private var tint: NSColor?
    private var isAnimated = false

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
        tint = color
        self.isPlaying = isPlaying
        self.isAnimated = isAnimated
        needsLayout = true
    }

    override func layout() {
        super.layout()
        let barWidth = bounds.width / Double(bars.count * 2 - 1)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        var color: CGColor?
        effectiveAppearance.performAsCurrentDrawingAppearance { color = (tint ?? .labelColor).cgColor }
        for (index, bar) in bars.enumerated() {
            let pattern = Self.patterns[index]
            bar.backgroundColor = color
            bar.cornerRadius = barWidth / 2
            bar.position = CGPoint(x: (Double(index * 2) + 0.5) * barWidth, y: bounds.midY)
            bar.bounds = CGRect(x: 0, y: 0, width: barWidth, height: isPlaying ? bounds.height * pattern[0] : barWidth)
            bar.removeAllAnimations()
            if isAnimated { bar.add(animation(for: pattern, index: index), forKey: "wave") }
        }
        CATransaction.commit()
    }

    private func animation(for pattern: [Double], index: Int) -> CAAnimation {
        let animation = CAKeyframeAnimation(keyPath: "bounds.size.height")
        animation.values = pattern.map { $0 * bounds.height }
        animation.duration = 1.1 + Double(index) * 0.13
        animation.calculationMode = .cubic
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        // Decorative motion does not need the full display refresh rate.
        animation.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 24)
        return animation
    }
}
