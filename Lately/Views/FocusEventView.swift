import SwiftUI

struct FocusEventView: View {
    var body: some View {
        HStack {
            Label("Study", systemImage: "book.fill")
                .font(.islandTitle)
            Spacer()
            Text("On")
                .font(.islandBody)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 18)
        .frame(maxHeight: .infinity)
    }
}
