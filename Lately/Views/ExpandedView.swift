import SwiftUI

struct ExpandedView: View {
    var model: IslandModel
    var namespace: Namespace.ID

    var body: some View {
        VStack(spacing: 0) {
            PlayerView(model: model, namespace: namespace)
                .frame(height: 176, alignment: .top)
            VStack(spacing: 14) {
                ControlGrid(model: model)
                LevelControls(model: model)
                SystemStrip(model: model)
                RecentFilesStrip(model: model)
            }
        }
        .padding(.horizontal, 20)
    }
}
