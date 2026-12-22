import SwiftUI

struct ControlTile: View {
    var title: String
    var subtitle: String
    var symbol: String
    var tint: Color
    var isOn = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.title3)
                    .symbolRenderingMode(isOn ? .multicolor : .monochrome)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 34, height: 34)
                    .background(isOn ? AnyShapeStyle(tint) : AnyShapeStyle(.white.opacity(0.16)), in: .circle)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.headline)
                    Text(subtitle)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .contentTransition(.opacity)
                }
                .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(9)
            .background(.white.opacity(0.1), in: .rect(cornerRadius: 26))
        }
        .buttonStyle(PressableButtonStyle())
    }
}
