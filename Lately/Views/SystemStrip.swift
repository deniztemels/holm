import SwiftUI

struct SystemStrip: View {
    var body: some View {
        HStack {
            ForEach(MockData.metrics) { metric in
                RingGauge(metric: metric)
            }
        }
    }
}
