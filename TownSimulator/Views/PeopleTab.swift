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
                        Text("\(list.count) \(g.info.people) you can get to know. More arrive as the town grows. What you say matters: each personality likes different things. The first chat and one hangout each day bring you closer.")
                        NavigationLink(g.party != nil ? "Party going on! Go back to it." : "Host a party") { PartyView() }
                    }
                    if !g.kids.isEmpty || g.babyDue != nil || !g.grownKids.isEmpty {
                        Section {
                            if let countdown = g.babyCountdown() {
                                Text("Baby on the way. \(countdown)")
                            }
                            ForEach(g.kids) { k in
                                NavigationLink { KidView(id: k.id) } label: { Text(g.describe(k)) }
                                    .accessibilityActions {
                                        Button("Play with \(k.name)") { store.run { $0.playWith(k.id) } }
                                    }
                            }
                            if !g.kids.isEmpty {
                                Button("Family dinner, \(Family.dinnerFood) \(g.info.food)") { store.run { $0.familyDinner() } }
                                    .accessibilityHint(g.dinnerCheck() ?? "Everyone gets closer: your partner and all your kids.")
                            }
                            ForEach(g.grownKids) { c in
                                NavigationLink { CitizenView(id: c.id) } label: { Text("\(c.name), your grown-up kid, a \(c.role).") }
                            }
                        } header: {
                            Text("Your family").accessibilityAddTraits(.isHeader)
                        }
                    }
                    Section {
                        ForEach(list) { c in
                            NavigationLink {
                                CitizenView(id: c.id)
                            } label: {
                                Text(g.describe(c))
                            }
                            .accessibilityActions {
                                Button("Ask how they're doing") { store.converse(c.id, .howAreYou) }
                            }
                        }
                    } header: {
                        Text("Residents").accessibilityAddTraits(.isHeader)
                    }
                }
                .textCase(nil)
                .navigationTitle("People")
                .navigationDestination(isPresented: Binding(get: { store.demoCitizenID != nil },
                                                            set: { if !$0 { store.demoOpen = nil } })) {
                    if let id = store.demoCitizenID { CitizenView(id: id) }
                }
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
                    Text("\(c.name) is a \(c.personality.word) \(c.role).\(c.yourKid == true ? " Your kid, all grown up." : "")")
                    if let best = g.bestAt(c) { Text(best) }
                    if g.rivalID == c.id {
                        Text("\(c.name) is your rival. Deal with them on the Town tab, or become friends, 60 of 100, to make peace.")
                    }
                    Text("\(Social.friendshipWord(c)). Friendship \(c.friendship) of 100.")
                    Text("\(c.name) is \(g.mood(c).word) today.\(g.mood(c) == .upset || g.mood(c) == .down ? (c.moodReason.map { " \($0)" } ?? "") : "")")
                    if g.activePlea?.citizenID == c.id {
                        Button("\(c.name) needs you right now. Go to them.") { store.showPlea = true }
                    }
                    if let v = g.vote, !v.asked.contains(c.id) {
                        Button("Ask for their vote on \(Laws.name(v.law))") { store.townHall { $0.lobby(c.id) } }
                    }
                    if g.mood(c) == .down {
                        Button("Ask what's wrong") { store.cheerUp(c.id) }
                    }
                    if g.canApologize(c) {
                        Button("Say sorry") { store.apologize(c.id) }
                            .accessibilityHint("Works best after a gift or some time together today.")
                    }
                    if let job = g.workplace(c) {
                        NavigationLink("Works at \(g.name(of: job)). Go there.") { BuildingDetailView(id: job.id) }
                    }
                    Text(g.knowsFavorite(c) ? "Favorite gift: \(gifts[c.favoriteGift].name)." : "Favorite gift: you'll find out once you're friends.")
                    if let r = g.request, r.citizenID == c.id {
                        Text("Asking you: \(g.goalText(r.goal))")
                    }
                }
                if let words = store.lastWords[c.id] {
                    Section {
                        Text(words)
                    } header: {
                        Text("Last conversation").accessibilityAddTraits(.isHeader)
                    }
                }
                Section {
                    ForEach(g.topics(for: c)) { topic in
                        Button(topic.label) { store.converse(c.id, topic) }
                    }
                } header: {
                    Text(g.talkedToday(c) ? "Talk (just chatting now, you already got closer today)" : "Talk").accessibilityAddTraits(.isHeader)
                }
                Section {
                    Button(Activity.walk.label) { store.hangOut(c.id, .walk) }
                    Button(Activity.meal.label) { store.hangOut(c.id, .meal) }
                    Menu {
                        ForEach(1...5, id: \.self) { n in
                            Button("Guess \(n)") { store.hangOut(c.id, .game, guess: n) }
                        }
                    } label: {
                        Text(Activity.game.label)
                    }
                    .accessibilityHint("\(c.name) thinks of a number from 1 to 5. Guess right for a bigger friendship boost.")
                } header: {
                    Text(g.hungOutToday(c) ? "Hang out (done for today)" : "Hang out, once a day").accessibilityAddTraits(.isHeader)
                }
                let known = g.knownFacts(c)
                Section {
                    if known.isEmpty {
                        Text("Nothing yet. Ask about them to learn more.")
                    } else {
                        ForEach(Array(known.enumerated()), id: \.offset) { _, fact in Text(fact) }
                    }
                    if known.count >= 4 {
                        Text(g.dreamCameTrue(c) ? "Their dream came true. You built a \(info.building(g.dream(c)).name)!" : "Build a \(info.building(g.dream(c)).name) to make their dream come true.")
                    }
                } header: {
                    Text("What you know about \(c.name)").accessibilityAddTraits(.isHeader)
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
                let places = g.datePlaces()
                if places.isEmpty {
                    Button("Go on a date, \(Social.dateCost) \(g.info.coins)") { store.goOnDate(c.id, at: nil) }
                        .accessibilityHint("Dates bring you closer. Build a park, restaurant or museum for more places to go.")
                } else {
                    ForEach(places, id: \.self) { place in
                        Button("Date at the \(g.info.building(place).name), \(Social.dateCost) \(g.info.coins)") { store.goOnDate(c.id, at: place) }
                            .accessibilityHint("Their favorite place makes the date extra special. After a few dates, you can ask to be partners.")
                    }
                }
            case .askPartner:
                Button("Ask \(c.name) to be your partner") { store.askPartner(c.id) }
            case .none:
                if c.yourKid == true {
                    Text("\(c.name) is your kid. You love them, and they love you.")
                } else if c.romance == .partner {
                    Text("\(c.name) is your partner. Being together makes the whole town a little happier.")
                    Button("Talk about having a baby") { store.run(about: c.id) { $0.talkAboutBaby() } }
                        .accessibilityHint(g.babyCheck() ?? "If \(c.name) says yes, you'll have a baby in \(Family.babyMonths) game months, \(Family.babyDays) days.")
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
