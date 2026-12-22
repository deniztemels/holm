import SwiftUI

/// The album cover. A new track turns it around its vertical axis and comes up on the back.
struct FlippingCover: View {
    var cover: Cover?
    @State private var faces: [Cover?]
    @State private var halfTurns = 0
    @State private var angle = 0.0

    init(cover: Cover?) {
        self.cover = cover
        _faces = State(initialValue: [cover, nil])
    }

    var body: some View {
        TurningCard(angle: angle, front: faces[0]?.image, back: faces[1]?.image)
            .onChange(of: cover) { old, new in
                guard let old, let new, old.track != new.track, !IslandMotion.reduceMotion else {
                    withAnimation(IslandMotion.contentIn) { faces[visibleFace] = new }
                    return
                }
                halfTurns += new.isBackward ? -1 : 1
                faces[visibleFace] = new
                withAnimation(.spring(duration: 0.7, bounce: 0.25)) { angle = Double(halfTurns) * 180 }
            }
            .accessibilityHidden(true)
    }

    private var visibleFace: Int { abs(halfTurns % 2) }
}

/// Picks the face from the angle of the current frame, so a turn can be interrupted at any point.
private struct TurningCard: View, @MainActor Animatable {
    var angle: Double
    var front: NSImage?
    var back: NSImage?

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        let radians = angle * .pi / 180
        let showsFront = cos(radians) >= 0

        CoverFace(image: showsFront ? front : back)
            // Seen from behind, the back would be a mirror image.
            .scaleEffect(x: showsFront ? 1 : -1)
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .scaleEffect(1 - 0.1 * abs(sin(radians)))
    }
}

private struct CoverFace: View {
    var image: NSImage?

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            Group {
                if let image {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "music.note")
                        .font(.system(size: side * 0.42, weight: .medium))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(white: 0.2))
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipShape(.rect(cornerRadius: side * 0.24))
        }
    }
}
