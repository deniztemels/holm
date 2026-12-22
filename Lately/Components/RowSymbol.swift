import SwiftUI

struct RowSymbol: View {
    var symbol: String
    var tint = AnyShapeStyle(.primary)

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(tint)
            .frame(width: 28, height: 28)
            .background(.controlFill(.control), in: .circle)
            .accessibilityHidden(true)
    }
}
