import IslandCore
import SwiftUI

/// The translation in large letters, and above it what it was made from.
struct TranslationScreen: View {
    var model: IslandModel
    private var store: TranslationStore { model.translation }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(store.original)
                .font(.islandDetail)
                .foregroundStyle(Color.islandSecondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            answer
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(.blurReplace)
            HStack(spacing: 8) {
                if let plan = store.plan {
                    Text("\(TranslationStore.name(of: plan.source)) to \(TranslationStore.name(of: plan.target))")
                        .font(.islandDetail)
                        .foregroundStyle(Color.islandSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                switch store.state {
                case .done(let text):
                    TextButton(title: store.hasCopied ? "Copied" : "Copy", isMain: true, color: .islandClipboard) {
                        Haptics.step()
                        model.shelf.copy(text)
                        store.noteCopy()
                    }
                case .missing:
                    TextButton(title: "Try Again", action: store.tryAgain)
                    TextButton(title: "Open Settings", isMain: true, color: .islandClipboard, action: SystemSettings.openLanguages)
                case .working, .failed: EmptyView()
                }
            }
            .frame(minHeight: 34)
        }
        .animation(IslandMotion.contentIn, value: store.state)
    }

    @ViewBuilder private var answer: some View {
        switch store.state {
        case .working: note("Translating…")
        case .failed(let reason): note(reason)
        case .missing: note("macOS has to load these languages once. They are under Translation Languages.")
        case .done(let text):
            // A long one scrolls instead of filling the screen.
            ViewThatFits(in: .vertical) {
                words(text)
                ScrollView { words(text).padding(.bottom, 18) }.modifier(FadesAtEnd(isLong: true))
            }
            .frame(maxHeight: 220)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func words(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 19, weight: .semibold))
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.islandTitle)
    }
}
