import IslandCore
import SwiftUI

struct IslandContent: View {
    var model: IslandModel

    var body: some View {
        let layout = model.layout

        ZStack(alignment: .top) {
            switch model.phase {
            case .closed:
                ClosedView(model: model)
                    .frame(
                        width: max(layout.width, IslandLayout.minimumTarget.width),
                        height: max(layout.height, IslandLayout.minimumTarget.height)
                    )
                    .transition(.liquid)
            case .announcement, .peek:
                PeekView(model: model)
                    .padding(.top, layout.topInset)
                    .frame(width: layout.width, height: layout.height)
                    .transition(.liquid)
            case .receiving:
                ReceivingView(shelf: model.shelf)
                    .padding(.top, layout.topInset)
                    .frame(width: layout.width, height: layout.height)
                    .transition(.liquid)
            case .open:
                OpenView(model: model)
                    .padding(.top, layout.topInset)
                    .frame(width: layout.width)
                    .transition(.liquid)
            }
        }
    }
}
