import SwiftUI

struct IslandView: View {
    var model: IslandModel
    @Namespace private var namespace

    var body: some View {
        let layout = IslandLayout(mode: model.mode)

        ZStack(alignment: .top) {
            IslandBackground(layout: layout)

            ZStack(alignment: .top) {
                switch model.mode {
                case .idle:
                    IdleView(model: model, namespace: namespace)
                        .transition(.blurReplace)
                case .event(let event):
                    EventView(event: event, model: model, namespace: namespace)
                        .id(event)
                        .transition(.blurReplace)
                case .expanded:
                    ExpandedView(model: model, namespace: namespace)
                        .transition(.blurReplace)
                case .detail(let detail):
                    DetailView(detail: detail, model: model)
                        .id(detail)
                        .transition(.blurReplace)
                }
            }
            .frame(width: layout.width, height: layout.height, alignment: .top)
            .clipShape(.rect(cornerRadius: layout.cornerRadius))
        }
        .frame(width: layout.width, height: layout.height)
        .scaleEffect(model.isHovering && !model.mode.isOpen ? 1.05 : 1, anchor: .top)
        .animation(IslandMotion.control, value: model.isHovering)
        .padding(.top, IslandLayout.topInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.colorScheme, .dark)
        // The interface is English only, so numbers follow the same convention.
        .environment(\.locale, Locale(identifier: "en_US"))
    }
}
