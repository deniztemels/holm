import SwiftUI

struct WeatherDetail: View {
    var body: some View {
        VStack(spacing: 20) {
            HStack(spacing: 16) {
                Image(systemName: "cloud.fill")
                    .font(.largeTitle)
                    .accessibilityHidden(true)
                Text("8°")
                    .font(.system(size: 52, weight: .light))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cloudy")
                        .font(.headline)
                    Text("Feels like 5°, rain at 19")
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 8)
            HStack {
                ForEach(MockData.forecast) { hour in
                    VStack(spacing: 8) {
                        Text(hour.hour)
                            .foregroundStyle(.secondary)
                        Image(systemName: hour.symbol)
                            .symbolRenderingMode(.multicolor)
                            .font(.title3)
                            .frame(height: 22)
                        Text("\(hour.temperature)°")
                            .bold()
                    }
                    .font(.callout)
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.vertical, 14)
            .background(.white.opacity(0.1), in: .rect(cornerRadius: 20))
        }
    }
}
