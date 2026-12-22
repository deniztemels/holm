import SwiftUI

/// Leads to the place where the user can change the answer.
struct BlockedRow: View {
    var text: String
    var pane: SystemSettings.Pane

    var body: some View {
        HStack(spacing: 8) {
            Text(text)
                .font(.islandDetail)
                .foregroundStyle(Color.islandSecondary)
            Spacer(minLength: 0)
            TextButton(title: "Open Settings") { SystemSettings.open(pane) }
        }
    }
}
