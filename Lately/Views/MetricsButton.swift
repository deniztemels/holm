import SwiftUI

struct MetricsButton: View {
    var model: IslandModel

    var body: some View {
        Button(action: showDetail) {
            MetricsRow()
                .frame(width: 164)
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func showDetail() { model.show(.system) }
}
