import SwiftUI

struct EventSymbol: View {
    var name: String
    var color: Color

    var body: some View {
        Image(systemName: name)
            .font(.title2)
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(color.opacity(0.2), in: .rect(cornerRadius: 12))
            .accessibilityHidden(true)
    }
}
