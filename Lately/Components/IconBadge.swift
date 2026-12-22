import SwiftUI

struct IconBadge: View {
    var symbol: String
    var color: Color

    var body: some View {
        Image(systemName: symbol)
            .font(.islandTitle)
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(color.gradient, in: .rect(cornerRadius: 9))
            .accessibilityHidden(true)
    }
}
