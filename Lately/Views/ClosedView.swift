import IslandCore
import SwiftUI

/// The closed island. A symbol and a short text, or nothing at all.
struct ClosedView: View {
    var model: IslandModel

    var body: some View {
        Button { model.open() } label: {
            HStack(spacing: model.notch == nil ? 6 : 0) {
                if let activity = model.activities.first {
                    if let notch = model.notch {
                        // The camera covers the middle, so the symbol goes left of it and the text right.
                        HStack(spacing: 3) {
                            ClosedSymbol(activity: activity)
                            moreDot
                        }
                        .frame(width: NotchGeometry.sideWidth)
                        Spacer(minLength: notch.width)
                        ClosedText(activity: activity)
                            .minimumScaleFactor(0.8)
                            .frame(width: NotchGeometry.sideWidth)
                    } else {
                        ClosedSymbol(activity: activity)
                        ClosedText(activity: activity)
                        moreDot
                    }
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .modifier(NotchAppearance(isOnNotch: model.notch != nil))
        .accessibilityLabel("Lately")
        .accessibilityValue(model.activities.first.map { "\($0.title), \($0.detail)" } ?? "All clear")
        .accessibilityHint("Opens the island")
    }

    /// A second activity is only hinted at.
    @ViewBuilder private var moreDot: some View {
        if model.activities.count > 1 {
            Circle()
                .fill(.secondary)
                .frame(width: 4, height: 4)
        }
    }
}

/// Next to the camera the island is black in every appearance.
private struct NotchAppearance: ViewModifier {
    var isOnNotch: Bool

    func body(content: Content) -> some View {
        if isOnNotch {
            content.environment(\.colorScheme, .dark)
        } else {
            content
        }
    }
}
