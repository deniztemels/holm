import SwiftUI

/// Volume, output and the state of the Mac, without another tap in between.
struct ControlsScreen: View {
    var model: IslandModel

    var body: some View {
        VStack(spacing: 18) {
            SoundControls(store: model.audio)
            SystemGauges(store: model.system)
        }
    }
}
