import SwiftUI

/// The end of a long list melts away instead of a scroll bar, which would lie on the buttons of its rows.
struct FadesAtEnd: ViewModifier {
    private static let height = 22.0

    var isLong: Bool

    func body(content: Content) -> some View {
        content
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.never)
            // The last row comes out of the fade when it is scrolled to.
            .contentMargins(.bottom, isLong ? Self.height : 0, for: .scrollContent)
            .mask {
                VStack(spacing: 0) {
                    Color.black
                    LinearGradient(colors: [.black, .black.opacity(isLong ? 0 : 1)], startPoint: .top, endPoint: .bottom)
                        .frame(height: Self.height)
                }
            }
    }
}
