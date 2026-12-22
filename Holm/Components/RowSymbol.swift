import SwiftUI

struct RowSymbol: View {
    var symbol: String
    var tint: Color?
    var size = 40.0
    /// Shakes now and then until somebody reacts.
    var isCalling = false
    /// Lights up the waves of a speaker one after another.
    var level: Double?

    var body: some View {
        Image(systemName: symbol, variableValue: level)
            // A symbol of several layers stays black if it is first drawn inside of a blurred transition.
            .symbolRenderingMode(.monochrome)
            .font(.system(size: size * 0.43, weight: .medium))
            .foregroundStyle(tint ?? .primary)
            .symbolEffect(.wiggle, options: .repeat(.periodic(delay: 1.2)), isActive: isCalling && !IslandMotion.reduceMotion)
            .frame(width: size, height: size)
            .background(tint.map { AnyShapeStyle($0.opacity(0.24)) } ?? AnyShapeStyle(.controlFill(.control)), in: .circle)
            .background(tint == nil ? .clear : .black.opacity(0.55), in: .circle)
            .accessibilityHidden(true)
    }
}
