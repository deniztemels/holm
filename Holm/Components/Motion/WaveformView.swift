import SwiftUI

/// Core Animation runs the bars in the render server, so an idle island costs almost no CPU.
struct WaveformView: NSViewRepresentable {
    var isPlaying: Bool
    var color: NSColor?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeNSView(context: Context) -> WaveformLayerView {
        let view = WaveformLayerView()
        view.setAccessibilityHidden(true)
        return view
    }

    func updateNSView(_ view: WaveformLayerView, context: Context) {
        view.update(isPlaying: isPlaying, color: color, isAnimated: isPlaying && !reduceMotion && !DebugOptions.reducesMotion)
    }
}
