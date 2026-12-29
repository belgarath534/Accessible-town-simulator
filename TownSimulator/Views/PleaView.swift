import SwiftUI

/// Your partner needs you right now. You can't put this off: answer, or say no and live with it.
struct PleaView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            if let g = store.game, let p = g.activePlea, let c = g.citizen(p.citizenID) {
                List {
                    Section {
                        Text(p.text)
                    } header: {
                        Text(tr("\(c.name) needs you")).accessibilityAddTraits(.isHeader)
                    }
                    Section {
                        ForEach(g.responses(for: p)) { r in
                            Button(r.label(c.name)) { store.answerPlea(r) }
                        }
                    } header: {
                        Text(tr("What do you do?")).accessibilityAddTraits(.isHeader)
                    }
                    Section {
                        Button(tr("Not right now, I'm busy"), role: .destructive) { store.ignorePlea() }
                            .accessibilityHint(tr("\(c.name) will be upset with you for a few days."))
                    }
                }
                .navigationTitle(c.name)
                .navigationBarTitleDisplayMode(.inline)
            } else {
                Button(tr("Close")) { dismiss() }
            }
        }
        .interactiveDismissDisabled()
    }
}
