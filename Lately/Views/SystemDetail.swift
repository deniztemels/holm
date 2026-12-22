import SwiftUI

struct SystemDetail: View {
    var body: some View {
        VStack(spacing: 2) {
            MetricsRow()
                .padding(.bottom, 8)
            ForEach(MockData.processes) { process in
                DetailRow(item: process)
            }
        }
    }
}
