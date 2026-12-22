import SwiftUI

struct ExpandedView: View {
    var model: IslandModel
    var namespace: Namespace.ID

    var body: some View {
        ArtworkView(track: model.track, cornerRadius: 14)
            .matchedGeometryEffect(id: "artwork", in: namespace)
            .frame(width: 64, height: 64)
            .padding(20)
    }
}
