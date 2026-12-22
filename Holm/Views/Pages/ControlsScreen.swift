import SwiftUI

/// Volume, output and the state of the Mac, without another tap in between.
struct ControlsScreen: View {
    var model: IslandModel

    var body: some View {
        VStack(spacing: 20) {
            SoundControls(store: model.audio)
                .readableOnGlass()
            SystemFigures(store: model.system)
                .readableOnGlass()
        }
    }
}
