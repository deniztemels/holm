import SwiftUI

struct ScreenHeader: View {
    var title: String
    var back: () -> Void

    var body: some View {
        HStack {
            CircleButton(title: "Back", symbol: "chevron.left", size: 32, action: back)
            Spacer()
        }
        .overlay {
            Text(title)
                .font(.islandTitle)
                .accessibilityAddTraits(.isHeader)
        }
    }
}
