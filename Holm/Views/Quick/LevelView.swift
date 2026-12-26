import IslandCore
import SwiftUI

/// The volume or the brightness while two fingers or the keys change it, as small as the ringer of an iPhone.
struct LevelView: View {
    nonisolated static let width = 146.0
    /// Room on each side of a camera housing.
    nonisolated static let side = 58.0
    private static let thickness = 5.0

    var model: IslandModel
    /// Stays while the view fades out, when the model has already forgotten it.
    @State private var kind = IslandModel.Level.volume

    var body: some View {
        let level = (kind == .volume ? model.audio.volume : model.brightness.level) ?? 0
        let isAround = model.notch != nil
        HStack(spacing: 0) {
            LevelSymbol(kind: kind, level: level)
                .frame(width: isAround ? Self.side : 34)
            // The camera covers the middle.
            if isAround { Spacer(minLength: 0) }
            LevelBar(level: level, thickness: Self.thickness)
                .padding(.leading, isAround ? 8 : 4)
                .padding(.trailing, 14)
                .frame(width: isAround ? Self.side : nil)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(.rect)
        .onTapGesture { model.open() }
        .onAppear { follow() }
        .onChange(of: model.shownLevel) { follow() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind == .volume ? "Volume" : "Brightness")
        .accessibilityValue(Text(level, format: .percent.precision(.fractionLength(0))))
    }

    private func follow() {
        if let shown = model.shownLevel { kind = shown }
    }
}

private struct LevelSymbol: View {
    var kind: IslandModel.Level
    var level: Double

    var body: some View {
        Image(systemName: symbol, variableValue: kind == .volume ? level : nil)
            // A symbol of several layers stays black if it is first drawn inside of a blurred transition.
            .symbolRenderingMode(.monochrome)
            .font(.system(size: 14, weight: .semibold))
            .contentTransition(IslandMotion.reduceMotion ? .identity : .symbolEffect(.replace.magic(fallback: .replace)))
            .animation(IslandMotion.control, value: symbol)
    }

    private var symbol: String {
        switch kind {
        case .volume: level == 0 ? "speaker.slash.fill" : "speaker.wave.3.fill"
        case .brightness: level < 0.5 ? "sun.min.fill" : "sun.max.fill"
        }
    }
}

private struct LevelBar: View {
    var level: Double
    var thickness: Double
    @State private var width = 1.0

    var body: some View {
        Capsule()
            .fill(.white.opacity(0.26))
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(.white)
                    // Nothing is left of it once there is no sound.
                    .frame(width: level == 0 ? 0 : LevelGeometry(length: width, thickness: thickness).fillLength(for: level))
            }
            .frame(height: thickness)
            .clipShape(.capsule)
            .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
            // A key moves it by whole steps, which would jump.
            .animation(IslandMotion.reduceMotion ? nil : .snappy(duration: 0.18), value: level)
    }
}
