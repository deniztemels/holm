import SwiftUI

struct WeatherDetail: View {
    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                Image(systemName: "cloud.fill")
                    .font(.system(size: 26))
                    .accessibilityHidden(true)
                Text("8°")
                    .font(.system(size: 36, weight: .regular))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cloudy")
                        .font(.islandTitle)
                    Text("Feels like 5°, rain at 19")
                        .font(.islandDetail)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 8)
            HStack {
                ForEach(MockData.forecast) { hour in
                    VStack(spacing: 5) {
                        Text(hour.hour)
                            .foregroundStyle(.secondary)
                        Image(systemName: hour.symbol)
                            .symbolRenderingMode(.multicolor)
                            .font(.islandTitle)
                            .frame(height: 16)
                        Text("\(hour.temperature)°")
                            .fontWeight(.semibold)
                    }
                    .font(.islandDetail)
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.vertical, 9)
            .background(.controlFill(.control), in: .rect(cornerRadius: 16))
        }
    }
}
