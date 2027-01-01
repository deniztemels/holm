import IslandCore
import SwiftUI

/// The apps that are open, to choose some from, and how long to stay in them: for one timer or for a whole pomodoro.
struct NewStay: View {
    private static let rowHeight = 40.0
    /// Half of the next row says that there are more.
    private static let visibleRows = 3.5

    var store: TimerStore
    var apps: AppWatch
    var preferences: Preferences
    /// Taken once, so nothing changes its place under the pointer.
    @State private var offered: [Stay.App] = []
    /// They are fetched beside the page, which is on its way in the meantime.
    @State private var hasIcons = false
    @Namespace private var selection

    var body: some View {
        let chosen = preferences.stayApps
        let rows = (offered.count + 1) / 2
        VStack(spacing: 12) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(0..<rows, id: \.self) { row in
                        HStack(spacing: 8) {
                            ForEach(offered[(row * 2)..<min(row * 2 + 2, offered.count)], id: \.id) { app in
                                AppRow(app: app, isChosen: chosen.contains { $0.id == app.id }, hasIcon: hasIcons) { toggle(app) }
                            }
                            // The last one alone is not wider than the others.
                            if row * 2 + 1 == offered.count { Color.clear }
                        }
                        .frame(height: Self.rowHeight)
                    }
                }
            }
            .modifier(FadesAtEnd(isLong: Double(rows) > Self.visibleRows))
            .frame(height: min(Double(rows), Self.visibleRows) * Self.rowHeight)
            .padding(.horizontal, -6)
            HStack(spacing: 2) {
                kind("Timer", isRounds: false)
                kind("Pomodoro", isRounds: true)
                Spacer(minLength: 8)
                Text(remark(isEmpty: chosen.isEmpty))
                    .font(.islandDetail)
                    .foregroundStyle(Color.islandSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .contentTransition(.opacity)
            }
            HStack(spacing: 8) {
                SoftButton(title: "Start", color: .islandStay) { store.start(in: chosen) }
                    .disabled(chosen.isEmpty)
                    .opacity(chosen.isEmpty ? 0.4 : 1)
                Spacer(minLength: 0)
                CircleButton(title: "5 minutes less", symbol: "minus", size: 30) { store.changeStay(by: -5) }
                Text(RemainingTime.clock(Double(store.stayMinutes) * 60))
                    .font(.system(size: 44, weight: .light))
                    .monospacedDigit()
                    .kerning(-0.5)
                    .foregroundStyle(Color.islandStay)
                    .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText(value: Double(store.stayMinutes)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(height: 46)
                    .accessibilityLabel("\(store.stayMinutes) minutes")
                CircleButton(title: "5 minutes more", symbol: "plus", size: 30) { store.changeStay(by: 5) }
            }
        }
        .animation(IslandMotion.control, value: chosen)
        .animation(IslandMotion.control, value: store.staysForRounds)
        .animation(IslandMotion.control, value: store.stayMinutes)
        .animation(IslandMotion.contentIn, value: hasIcons)
        .onAppear {
            // One that was chosen and is closed now can still be taken away.
            offered = chosen + apps.open.filter { app in !chosen.contains { $0.id == app.id } }
        }
        .task {
            await AppIcon.prepare(offered.map(\.id))
            hasIcons = true
        }
    }

    /// The rest of a pomodoro is chosen on its own page.
    private func remark(isEmpty: Bool) -> String {
        if isEmpty { return "Choose your apps" }
        guard store.staysForRounds else { return "" }
        return "\(store.plan.rounds) \(store.plan.rounds == 1 ? "round" : "rounds"), \(store.plan.shortBreak) min break"
    }

    private func kind(_ title: String, isRounds: Bool) -> some View {
        let isSelected = store.staysForRounds == isRounds
        return Button { store.staysForRounds = isRounds } label: {
            Text(title)
                .font(.islandBody)
                .foregroundStyle(isSelected ? Color.islandStay : .islandSecondary)
                .padding(.horizontal, 12)
                .frame(height: 28)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(Color.islandStay.opacity(0.22))
                            .matchedGeometryEffect(id: "selection", in: selection)
                    }
                }
                .contentShape(.capsule)
        }
        .buttonStyle(PressableButtonStyle())
        .keyboardReachable(in: .capsule) { store.staysForRounds = isRounds }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func toggle(_ app: Stay.App) {
        Haptics.step()
        if let index = preferences.stayApps.firstIndex(where: { $0.id == app.id }) {
            preferences.stayApps.remove(at: index)
        } else {
            preferences.stayApps.append(app)
        }
    }
}

/// Like a row of the clipboard: a pane only under the pointer.
private struct AppRow: View {
    var app: Stay.App
    var isChosen: Bool
    var hasIcon: Bool
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ZStack {
                    if hasIcon, let icon = AppIcon.image(of: app.id) {
                        Image(nsImage: icon)
                            .resizable()
                            .transition(.opacity)
                    }
                }
                .frame(width: 28, height: 28)
                Text(app.name)
                    .font(.islandTitle)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Circle()
                    .strokeBorder(isChosen ? .clear : .white.opacity(0.4), lineWidth: 1.5)
                    .background(isChosen ? Color.islandStay : .clear, in: .circle)
                    .overlay {
                        Image(systemName: "checkmark")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(.black.opacity(0.85))
                            .opacity(isChosen ? 1 : 0)
                    }
                    .frame(width: 18, height: 18)
            }
            .foregroundStyle(.white.opacity(isChosen || isHovered ? 1 : 0.8))
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.controlFill(isHovered ? .control : .clear), in: .rect(cornerRadius: 12))
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered)
        .keyboardReachable(in: .rect(cornerRadius: 12), action: action)
        .accessibilityLabel(app.name)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}
