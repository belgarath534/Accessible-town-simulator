import SwiftUI

/// The residents you can get to know: talk, give gifts, make friends, and maybe find love.
struct PeopleTab: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        NavigationStack {
            if let g = store.game {
                let list = g.people.sorted { order($0) > order($1) }
                List {
                    Section {
                        Text("\(list.count) \(g.info.people) you can get to know. More arrive as the town grows. Talking once a day makes you closer.")
                    }
                    Section {
                        ForEach(list) { c in
                            NavigationLink {
                                CitizenView(id: c.id)
                            } label: {
                                Text(g.describe(c))
                            }
                            .accessibilityActions {
                                Button("Talk") { store.talk(c.id) }
                            }
                        }
                    } header: {
                        Text("Residents").accessibilityAddTraits(.isHeader)
                    }
                }
                .textCase(nil)
                .navigationTitle("People")
                .endDayToolbar()
            }
        }
    }

    /// Partner first, then whoever you are closest to.
    private func order(_ c: Citizen) -> Int {
        switch c.romance {
        case .partner: return 1000
        case .dating: return 900
        case .none: return c.friendship
        }
    }
}

struct CitizenView: View {
    @EnvironmentObject var store: GameStore
    let id: Int
    @State private var confirmBreakUp = false

    var body: some View {
        if let g = store.game, let c = g.citizen(id) {
            let info = g.info
            let gifts = Social.gifts(g.theme)
            List {
                Section {
                    Text("\(c.name) is a \(c.personality.word) \(c.role).")
                    Text("\(Social.friendshipWord(c)). Friendship \(c.friendship) of 100.")
                    Text(g.knowsFavorite(c) ? "Favorite gift: \(gifts[c.favoriteGift].name)." : "Favorite gift: you'll find out once you're friends.")
                    if let r = g.request, r.citizenID == c.id {
                        Text("Asking you: \(g.goalText(r.goal))")
                    }
                }
                Section {
                    Button {
                        store.talk(c.id)
                    } label: {
                        Text(g.canTalk(c) ? "Talk" : "Talk again (already talked today)")
                    }
                } header: {
                    Text("Talk").accessibilityAddTraits(.isHeader)
                }
                Section {
                    ForEach(Array(gifts.enumerated()), id: \.offset) { index, gift in
                        let problem = g.giftCheck(c, index)
                        Button {
                            store.give(c.id, gift: index)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Give \(gift.name.lowercased())").font(.headline)
                                Text("Costs \(gift.cost) \(info.coins).\(problem.map { " \($0)" } ?? "")").font(.subheadline)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                } header: {
                    Text("Gifts, one a day").accessibilityAddTraits(.isHeader)
                }
                romanceSection(g, c)
            }
            .textCase(nil)
            .navigationTitle(c.name)
            .confirmationDialog("End things with \(c.name)?", isPresented: $confirmBreakUp, titleVisibility: .visible) {
                Button("End the relationship", role: .destructive) { store.breakUp(c.id) }
                Button("Stay together", role: .cancel) {}
            } message: {
                Text("\(c.name) will be sad, and your friendship will drop.")
            }
        } else {
            Text("They moved away.")
        }
    }

    @ViewBuilder
    private func romanceSection(_ g: GameState, _ c: Citizen) -> some View {
        Section {
            switch g.dateAction(c) {
            case .ask:
                Button("Ask \(c.name) on a date") { store.ask(c.id) }
                    .accessibilityHint(c.friendship < 50 ? "Become good friends first, or they will say no." : "The closer you are, the more likely they say yes.")
            case .goOut:
                Button("Go on a date, \(Social.dateCost) \(g.info.coins)") { store.goOnDate(c.id) }
                    .accessibilityHint("Dates bring you closer. After a few, you can ask to be partners.")
            case .askPartner:
                Button("Ask \(c.name) to be your partner") { store.askPartner(c.id) }
            case .none:
                if c.romance == .partner {
                    Text("\(c.name) is your partner. Being together makes the whole town a little happier.")
                } else if let other = g.people.first(where: { $0.romance != .none }) {
                    Text("You're with \(other.name).")
                }
            }
            if c.romance != .none {
                Button("End the relationship", role: .destructive) { confirmBreakUp = true }
            }
        } header: {
            Text("Romance").accessibilityAddTraits(.isHeader)
        }
    }
}
