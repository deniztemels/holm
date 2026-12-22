import SwiftUI

struct RowSymbol: View {
    var symbol: String
    var tint = AnyShapeStyle(.primary)

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(tint)
            .frame(width: 40, height: 40)
            .background(.controlFill(.control), in: .circle)
            .accessibilityHidden(true)
    }
}
