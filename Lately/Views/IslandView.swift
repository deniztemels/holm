import SwiftUI

struct IslandView: View {
    var model: IslandModel

    var body: some View {
        ZStack(alignment: .top) {
            IslandGlow(motion: model.motion, glow: model.glow)
            IslandGlass(
                motion: model.motion, isSolid: model.notch != nil && model.phase == .closed,
                topInset: model.layout.topInset
            )
            ZStack(alignment: .top) {
                IslandContent(model: model)
                    .focusSection()
                ZStack {
                    if model.showsPages {
                        PageDots(model: model)
                            .focusSection()
                            .transition(.liquid)
                    }
                }
                .animation(IslandMotion.contentIn, value: model.showsPages)
                .modifier(AtLowerEdge(motion: model.motion))
            }
            .modifier(FluidClip(motion: model.motion))
            .foregroundStyle(.white)
            if let notch = DebugOptions.simulatedNotch {
                // Hides what the camera housing would hide.
                UnevenRoundedRectangle(bottomLeadingRadius: 10, bottomTrailingRadius: 10)
                    .fill(.black)
                    .frame(width: notch.width, height: notch.height)
                    .allowsHitTesting(false)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
        // The interface is English only, so numbers follow the same convention.
        .environment(\.locale, Locale(identifier: "en_US"))
        #if DEBUG
        .transformEnvironment(\._colorSchemeContrast) { if DebugOptions.hasHighContrast { $0 = .increased } }
        #endif
    }
}
