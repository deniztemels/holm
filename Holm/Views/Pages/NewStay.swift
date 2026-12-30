import IslandCore
import SwiftUI

/// The apps that are open, to choose some from. A focus in them begins below.
struct NewStay: View {
    /// About three lines. The rest waits behind one more click.
    private static let few = 8

    var store: TimerStore
    var apps: AppWatch
    var preferences: Preferences
    /// Taken once, so nothing changes its place under the pointer.
    @State private var offered: [Stay.App] = []
    /// How many of them are shown at first. Whatever is chosen is always among them.
    @State private var first = few
    @State private var showsAll = false

    var body: some View {
        let chosen = preferences.stayApps
        VStack(alignment: .leading, spacing: 14) {
            Text(chosen.isEmpty ? "Choose the apps to stay in" : "Only these until the break")
                .font(.islandDetail)
                .foregroundStyle(Color.islandSecondary)
                .contentTransition(.opacity)
            FlowLayout(spacing: 6) {
                ForEach(showsAll ? offered : Array(offered.prefix(first)), id: \.id) { app in
                    AppChip(name: app.name, isChosen: chosen.contains { $0.id == app.id }) { toggle(app) }
                }
                if !showsAll, offered.count > first {
                    AppChip(name: "\(offered.count - first) more", isChosen: false, isQuiet: true) { showsAll = true }
                }
            }
            HStack {
                SoftButton(title: "Start Focus", color: .islandStay) { store.start(in: chosen) }
                    .disabled(chosen.isEmpty)
                    .opacity(chosen.isEmpty ? 0.4 : 1)
                Spacer(minLength: 8)
                Text(RemainingTime.clock(Double(store.plan.focus) * 60))
                    .font(.system(size: 48, weight: .light))
                    .monospacedDigit()
                    .kerning(-0.5)
                    .foregroundStyle(Color.islandStay)
                    .lineLimit(1)
                    .frame(height: 46)
                    .accessibilityLabel("\(store.plan.focus) minutes")
            }
        }
        .animation(IslandMotion.control, value: chosen)
        .animation(IslandMotion.contentIn, value: showsAll)
        .onAppear {
            let open = apps.open
            // One that was chosen and is closed now can still be taken away.
            first = max(Self.few, chosen.count)
            offered = chosen + open.filter { app in !chosen.contains { $0.id == app.id } }
        }
    }

    private func toggle(_ app: Stay.App) {
        if let index = preferences.stayApps.firstIndex(where: { $0.id == app.id }) {
            preferences.stayApps.remove(at: index)
        } else {
            preferences.stayApps.append(app)
        }
    }
}

private struct AppChip: View {
    var name: String
    var isChosen: Bool
    /// Leads to more and is none of them.
    var isQuiet = false
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(name)
                .font(.islandBody)
                .lineLimit(1)
                .foregroundStyle(isChosen ? Color.islandStay : isQuiet ? .islandSecondary : .white)
                .padding(.horizontal, 12)
                .frame(maxWidth: 170)
                .fixedSize()
                .frame(height: 30)
                .background(isChosen ? AnyShapeStyle(Color.islandStay.opacity(isHovered ? 0.36 : 0.26)) : AnyShapeStyle(.controlFill(isHovered ? .hovered : isQuiet ? .row : .control)), in: .capsule)
                .background(.black.opacity(isChosen ? 0.6 : 0), in: .capsule)
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered)
        .keyboardReachable(in: .capsule, action: action)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

/// One after another, and on to the next line where there is no more room.
private struct FlowLayout: Layout {
    var spacing: Double

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let frames = frames(in: width, subviews)
        return CGSize(width: proposal.width ?? frames.map(\.maxX).max() ?? 0, height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, frame) in zip(subviews, frames(in: bounds.width, subviews)) {
            view.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: ProposedViewSize(frame.size))
        }
    }

    private func frames(in width: Double, _ subviews: Subviews) -> [CGRect] {
        var x = 0.0, y = 0.0, line = 0.0
        return subviews.map { view in
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += line + spacing
                line = 0
            }
            defer { x += size.width + spacing }
            line = max(line, size.height)
            return CGRect(origin: CGPoint(x: x, y: y), size: size)
        }
    }
}
