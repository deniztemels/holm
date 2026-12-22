import SwiftUI

struct IslandView: View {
    var model: IslandModel

    var body: some View {
        ZStack(alignment: .top) {
            IslandGlass(motion: model.motion)
            IslandContent(model: model)
                .modifier(FluidClip(motion: model.motion))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
        .environment(\.colorScheme, .dark)
        // The interface is English only, so numbers follow the same convention.
        .environment(\.locale, Locale(identifier: "en_US"))
    }
}
