import SwiftUI

struct OpenView: View {
    var model: IslandModel

    var body: some View {
        ZStack(alignment: .top) {
            switch model.screen {
            case .home:
                HomeView(model: model)
                    .transition(.liquid)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: Double.self) { $0.size.height } action: { height in
            // Moving the outline while SwiftUI is still updating loses the change and freezes the shape.
            Task { model.contentHeightChanged(to: height) }
        }
    }
}
