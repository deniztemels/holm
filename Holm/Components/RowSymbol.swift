import SwiftUI

struct RowSymbol: View {
    var symbol: String
    var tint: Color?
    var size = 40.0
    /// Shakes now and then until somebody reacts.
    var isCalling = false
    /// Lights up the waves of a speaker one after another.
    var level: Double?
    /// Hops once when it appears, for something that comes by itself.
    var isNews = false
    @State private var hasAppeared = false

    var body: some View {
        picture
            .frame(width: size, height: size)
            .background(tint.map { AnyShapeStyle($0.opacity(0.24)) } ?? AnyShapeStyle(.controlFill(.control)), in: .circle)
            .background(tint == nil ? .clear : .black.opacity(0.55), in: .circle)
            .accessibilityHidden(true)
            .onAppear { hasAppeared = isNews && !IslandMotion.reduceMotion }
    }

    @ViewBuilder private var picture: some View {
        if isCalling, symbol == "bell.fill" {
            RingingBell(size: size * 0.43, color: tint ?? .primary)
        } else if isCalling, symbol == "cup.and.saucer.fill" {
            SteamingCup(size: size * 0.43, color: tint ?? .primary)
        } else {
            Image(systemName: symbol, variableValue: level)
                // A symbol of several layers stays black if it is first drawn inside of a blurred transition.
                .symbolRenderingMode(.monochrome)
                .font(.system(size: size * 0.43, weight: .medium))
                .foregroundStyle(tint ?? .primary)
                .symbolEffect(.wiggle, options: .repeat(.periodic(delay: 1.2)), isActive: isCalling && !IslandMotion.reduceMotion)
                .symbolEffect(.bounce, options: .speed(0.8), value: hasAppeared)
        }
    }
}
