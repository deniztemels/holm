import SwiftUI

struct IslandView: View {
    var model: IslandModel

    var body: some View {
        ZStack(alignment: .top) {
            IslandGlow(motion: model.motion, glow: model.glow)
            IslandGlass(
                motion: model.motion, isSolid: model.notch != nil && (model.phase == .closed || model.shownLevel != nil),
                topInset: model.layout.topInset,
                isForReading: model.isForReading
            )
            ZStack(alignment: .top) {
                IslandContent(model: model)
                    .focusSection()
                    .modifier(Stretched(motion: model.motion))
            }
            .modifier(FluidClip(motion: model.motion))
            .foregroundStyle(.white)
            ZStack {
                if model.showsPages {
                    PageTabs(model: model)
                        .focusSection()
                        // Inside of the transition, so the tabs stay on the edge while they leave.
                        .modifier(BelowLowerEdge(motion: model.motion))
                        .transition(TabsLeave())
                }
            }
            .animation(IslandMotion.contentIn, value: model.showsPages)
            .foregroundStyle(.white)
            // Behind the island, because they come out from under it.
            .zIndex(-1)
            if let notch = DebugOptions.simulatedNotch {
                // Hides what the camera housing would hide.
                UnevenRoundedRectangle(bottomLeadingRadius: 10, bottomTrailingRadius: 10)
                    .fill(.black)
                    .frame(width: notch.width, height: notch.height)
                    .allowsHitTesting(false)
            }
        }
        .modifier(Pulled(motion: model.motion))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
        // The interface is English only, so numbers follow the same convention.
        .environment(\.locale, Locale(identifier: "en_US"))
        #if DEBUG
        .transformEnvironment(\._colorSchemeContrast) { if DebugOptions.hasHighContrast { $0 = .increased } }
        #endif
    }
}

/// The content of a stretched island hangs in its middle.
private struct Stretched: ViewModifier {
    var motion: FluidMotion

    func body(content: Content) -> some View {
        content.offset(y: motion.stretch.value / 2)
    }
}

/// The outline grows by the pull, so half of it to the side leaves the other end where it was.
private struct Pulled: ViewModifier {
    var motion: FluidMotion

    func body(content: Content) -> some View {
        content.offset(x: motion.pull.value / 2)
    }
}
