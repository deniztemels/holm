import SwiftUI

struct ArtworkView: View {
    var track: Track
    var cornerRadius: Double

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(LinearGradient(colors: track.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                Circle()
                    .fill(.white.opacity(0.28))
                    .scaleEffect(0.55)
                    .offset(x: cornerRadius * 0.6, y: cornerRadius * 0.6)
                    .blur(radius: cornerRadius * 0.12)
            }
            .clipShape(.rect(cornerRadius: cornerRadius))
            .accessibilityHidden(true)
    }
}
