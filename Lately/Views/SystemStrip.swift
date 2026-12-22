import SwiftUI

struct SystemStrip: View {
    var model: IslandModel

    var body: some View {
        Button(action: showDetail) {
            HStack {
                ForEach(MockData.metrics) { metric in
                    RingGauge(metric: metric)
                }
            }
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func showDetail() { model.show(.system) }
}
