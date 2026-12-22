import SwiftUI

struct WiFiDetail: View {
    var model: IslandModel

    var body: some View {
        VStack(spacing: 2) {
            ForEach(MockData.networks) { network in
                Button {
                    model.selectNetwork(network.title)
                } label: {
                    DetailRow(item: network, isSelected: model.isWiFiOn && model.networkName == network.title)
                }
                .buttonStyle(PressableButtonStyle())
            }
        }
    }
}
