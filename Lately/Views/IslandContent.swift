import SwiftUI

struct IslandContent: View {
    var model: IslandModel

    var body: some View {
        let layout = IslandLayout(mode: model.mode)

        ZStack(alignment: .top) {
            switch model.mode {
            case .idle:
                IdleView(model: model)
                    .transition(.liquid)
            case .event(let event):
                EventView(event: event, model: model)
                    .frame(width: layout.width, height: layout.height)
                    .id(event)
                    .transition(.liquid)
            case .expanded:
                ExpandedView(model: model)
                    .frame(width: layout.width, height: layout.height)
                    .transition(.liquid)
            case .detail(let detail):
                DetailView(detail: detail, model: model)
                    .frame(width: layout.width, height: layout.height, alignment: .top)
                    .id(detail)
                    .transition(.liquid)
            }
        }
    }
}
