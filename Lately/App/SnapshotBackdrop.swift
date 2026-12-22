#if DEBUG
import SwiftUI

/// What the island is filmed over. Flat backdrops reveal edges that a busy one hides.
enum SnapshotBackdrop: String, CaseIterable {
    case dark
    case light
    case color
    case colorLight

    var appearance: NSAppearance? {
        switch self {
        case .dark, .color: NSAppearance(named: .darkAqua)
        case .light, .colorLight: NSAppearance(named: .aqua)
        }
    }
}

struct SnapshotBackdropView: View {
    var backdrop: SnapshotBackdrop

    var body: some View {
        Group {
            switch backdrop {
            case .dark: text(.white).background(Color(red: 0.098, green: 0.098, blue: 0.098))
            case .light: text(.black).background(Color(red: 0.949, green: 0.949, blue: 0.949))
            case .color, .colorLight:
                text(.white).background(
                    LinearGradient(colors: [.orange, .pink, .indigo, .teal], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
            }
        }
        .clipped()
        .ignoresSafeArea()
    }

    /// The first line sits where the menu bar is, the rest stands in for a window.
    private func text(_ color: Color) -> some View {
        Color.clear.overlay(alignment: .top) {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(0..<14, id: \.self) { _ in
                    Text("File  Edit  View  Window  Help   The quick brown fox jumps over the lazy dog again and again")
                }
            }
            .foregroundStyle(color)
            .fixedSize()
            .padding(.top, 4)
        }
    }
}
#endif
