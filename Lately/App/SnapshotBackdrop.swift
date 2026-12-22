#if DEBUG
import SwiftUI

/// Busy enough to show how the glass bends and blurs what is behind it.
struct SnapshotBackdrop: View {
    var body: some View {
        LinearGradient(colors: [.orange, .pink, .indigo, .teal], startPoint: .topLeading, endPoint: .bottomTrailing)
            .overlay {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(0..<14, id: \.self) { _ in
                        Text("File  Edit  View  Window  Help   The quick brown fox jumps over the lazy dog again and again")
                    }
                }
                .foregroundStyle(.white)
                .fixedSize()
            }
            .clipped()
            .ignoresSafeArea()
    }
}
#endif
