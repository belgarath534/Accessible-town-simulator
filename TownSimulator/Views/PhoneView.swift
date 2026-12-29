import SwiftUI

/// The mayor's phone: texts from friends, family and the town next door.
struct PhoneView: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        if let g = store.game {
            let texts = g.texts.reversed()
            List {
                if texts.isEmpty {
                    Text(tr("No texts yet. People will text you as they get to know you."))
                }
                ForEach(Array(texts)) { t in
                    Section {
                        Text(t.text)
                        if let a = t.answer, t.replies.indices.contains(a) {
                            Text(tr("You answered: \(t.replies[a].label)")).foregroundStyle(.secondary)
                        } else if t.replies.isEmpty {
                            Text(tr("You never answered.")).foregroundStyle(.secondary)
                        } else {
                            ForEach(Array(t.replies.enumerated()), id: \.offset) { i, r in
                                Button(tr("Reply: \(r.label)")) { store.run("sfx-good", about: t.citizenID) { $0.answerText(t.id, i) } }
                            }
                        }
                    } header: {
                        Text("\(t.from), \(t.day == g.day ? tr("today") : t.day == g.day - 1 ? tr("yesterday") : tr("day \(t.day)"))\(t.needsAnswer ? tr(", waiting for you") : "")")
                            .accessibilityAddTraits(.isHeader)
                    }
                }
            }
            .textCase(nil)
            .navigationTitle(tr("Phone"))
            .endDayToolbar()
            .onAppear { store.markTextsRead() }
        }
    }
}
