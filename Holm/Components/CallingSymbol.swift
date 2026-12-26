import SwiftUI

/// Moves again and again for a while, and then rests. Something that nobody answers must not keep the Mac busy all night.
struct Repeating<Content: View>: View {
    var times: Int
    var pause: Double
    @ViewBuilder var content: (Int) -> Content
    @State private var round = 0

    var body: some View {
        content(round)
            .task {
                guard !IslandMotion.reduceMotion else { return }
                // The island opens first.
                try? await Task.sleep(for: .seconds(0.3))
                while !Task.isCancelled, round < times {
                    round += 1
                    try? await Task.sleep(for: .seconds(pause))
                }
            }
    }
}

/// A bell that hangs from its top, swings out and sends its sound to both sides.
struct RingingBell: View {
    var size: Double
    var color: Color
    var times = 12

    var body: some View {
        Repeating(times: times, pause: 1.9) { round in
            ZStack {
                ForEach([-1.0, 1], id: \.self) { side in
                    Waves(side: side)
                        .stroke(color, style: StrokeStyle(lineWidth: size * 0.09, lineCap: .round))
                        .frame(width: size * 1.7, height: size)
                        .keyframeAnimator(initialValue: Sound(), trigger: round) { waves, sound in
                            waves.scaleEffect(sound.scale).opacity(sound.opacity)
                        } keyframes: { _ in
                            KeyframeTrack(\.scale) {
                                LinearKeyframe(0.8, duration: 0.1)
                                CubicKeyframe(1.12, duration: 0.9)
                            }
                            KeyframeTrack(\.opacity) {
                                LinearKeyframe(0, duration: 0.1)
                                LinearKeyframe(0.9, duration: 0.15)
                                LinearKeyframe(0.7, duration: 0.35)
                                LinearKeyframe(0, duration: 0.4)
                            }
                        }
                }
                Image(systemName: "bell.fill")
                    .symbolRenderingMode(.monochrome)
                    .font(.system(size: size, weight: .medium))
                    .foregroundStyle(color)
                    .keyframeAnimator(initialValue: 0.0, trigger: round) { bell, angle in
                        bell.rotationEffect(.degrees(angle), anchor: UnitPoint(x: 0.5, y: 0.08))
                    } keyframes: { _ in
                        KeyframeTrack {
                            CubicKeyframe(20, duration: 0.11)
                            CubicKeyframe(-19, duration: 0.17)
                            CubicKeyframe(15, duration: 0.17)
                            CubicKeyframe(-11, duration: 0.17)
                            CubicKeyframe(7, duration: 0.17)
                            CubicKeyframe(-3, duration: 0.17)
                            CubicKeyframe(0, duration: 0.2)
                        }
                    }
            }
        }
        .accessibilityHidden(true)
    }

    private struct Sound {
        var scale = 0.8
        var opacity = 0.0
    }

    /// One arc beside the bell.
    private struct Waves: Shape {
        var side: Double

        nonisolated func path(in rect: CGRect) -> Path {
            Path { path in
                let middle = side < 0 ? 180.0 : 0
                path.addArc(
                    center: CGPoint(x: rect.midX, y: rect.midY), radius: rect.width / 2 - 1,
                    startAngle: .degrees(middle - 24), endAngle: .degrees(middle + 24), clockwise: false
                )
            }
        }
    }
}

/// A cup for a break. The steam rises from it, one wisp after another.
struct SteamingCup: View {
    var size: Double
    var color: Color
    var times = 8

    var body: some View {
        VStack(spacing: size * 0.02) {
            Repeating(times: times, pause: 2.2) { round in
                HStack(spacing: size * 0.13) {
                    ForEach(0..<3, id: \.self) { index in
                        Wisp()
                            .stroke(color, style: StrokeStyle(lineWidth: size * 0.09, lineCap: .round))
                            .frame(width: size * 0.12, height: size * 0.42)
                            .keyframeAnimator(initialValue: Steam(), trigger: round) { wisp, steam in
                                wisp.scaleEffect(y: steam.length, anchor: .bottom).offset(y: steam.height * size).opacity(steam.opacity)
                            } keyframes: { _ in
                                let wait = 0.05 + Double(index) * 0.22
                                KeyframeTrack(\.height) {
                                    LinearKeyframe(0.12, duration: wait)
                                    CubicKeyframe(-0.2, duration: 1.4)
                                }
                                KeyframeTrack(\.length) {
                                    LinearKeyframe(0.4, duration: wait)
                                    CubicKeyframe(1, duration: 1.4)
                                }
                                KeyframeTrack(\.opacity) {
                                    LinearKeyframe(0, duration: wait)
                                    LinearKeyframe(0.9, duration: 0.4)
                                    LinearKeyframe(0, duration: 1)
                                }
                            }
                    }
                }
                .offset(x: -size * 0.05)
            }
            Image(systemName: "cup.and.saucer.fill")
                .symbolRenderingMode(.monochrome)
                .font(.system(size: size * 0.92, weight: .medium))
                .foregroundStyle(color)
        }
        // The cup and not the steam stands in the middle.
        .offset(y: -size * 0.14)
        .accessibilityHidden(true)
    }

    private struct Steam {
        var height = 0.12
        var length = 0.4
        var opacity = 0.0
    }

    private struct Wisp: Shape {
        nonisolated func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
                path.addCurve(
                    to: CGPoint(x: rect.midX, y: rect.minY),
                    control1: CGPoint(x: rect.maxX + rect.width, y: rect.maxY - rect.height * 0.35),
                    control2: CGPoint(x: rect.minX - rect.width, y: rect.minY + rect.height * 0.35)
                )
            }
        }
    }
}
