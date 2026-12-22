import SwiftUI

/// Volume, output and the state of the Mac, without another tap in between.
struct ControlsScreen: View {
    var model: IslandModel

    var body: some View {
        VStack(spacing: Card.spacing) {
            SoundCard(store: model.audio)
            SystemCards(store: model.system)
        }
        .padding([.horizontal, .top], -Card.outset)
    }
}
