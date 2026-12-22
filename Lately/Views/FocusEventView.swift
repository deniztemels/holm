import SwiftUI

struct FocusEventView: View {
    var body: some View {
        HStack {
            Label("Study", systemImage: "book.fill")
                .font(.headline)
                .foregroundStyle(.indigo)
            Spacer()
            Text("On")
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .frame(height: 40)
    }
}
