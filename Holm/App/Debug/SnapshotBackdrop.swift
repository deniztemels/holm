#if DEBUG
import SwiftUI

/// What the island is filmed over. Flat backdrops reveal edges that a busy one hides.
enum SnapshotBackdrop: String, CaseIterable {
    case dark
    case light
    case color
    case colorLight
    /// For the pictures in the README, and only when it is asked for.
    case poster
    /// The picture of `-wallpaper <file>`, where it lies on the real desktop. For the README as well.
    case wallpaper

    static let picture = UserDefaults.standard.string(forKey: "wallpaper").flatMap(NSImage.init(contentsOfFile:))
    static let forTests: [SnapshotBackdrop] = [.dark, .light, .color, .colorLight]

    var appearance: NSAppearance? {
        switch self {
        case .dark, .color, .poster, .wallpaper: NSAppearance(named: .darkAqua)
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
            case .poster:
                MeshGradient(
                    width: 3, height: 3,
                    points: [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [0.45, 0.4], [1, 0.5], [0, 1], [0.5, 1], [1, 1]],
                    colors: [
                        Color(red: 0.13, green: 0.2, blue: 0.5), Color(red: 0.36, green: 0.27, blue: 0.7), Color(red: 0.78, green: 0.36, blue: 0.62),
                        Color(red: 0.1, green: 0.42, blue: 0.72), Color(red: 0.6, green: 0.42, blue: 0.82), Color(red: 1, green: 0.52, blue: 0.48),
                        Color(red: 0.08, green: 0.55, blue: 0.66), Color(red: 0.5, green: 0.6, blue: 0.9), Color(red: 1, green: 0.75, blue: 0.5)
                    ]
                )
            case .wallpaper:
                Color.black.overlay(alignment: .top) {
                    if let picture = SnapshotBackdrop.picture, let screen = NSScreen.screens.first?.frame.size {
                        Image(nsImage: picture).resizable().scaledToFill().frame(width: screen.width, height: screen.height).clipped()
                    }
                }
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
