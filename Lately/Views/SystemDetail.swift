import SwiftUI

struct SystemDetail: View {
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                ForEach(MockData.metrics) { metric in
                    RingGauge(metric: metric)
                }
            }
            .padding(.vertical, 8)
            ForEach(MockData.processes) { process in
                DetailRow(item: process)
            }
        }
    }
}
