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
                        Text(tr("\(list.count) \(g.info.people) you can get to know. More arrive as the town grows. What you say matters: each personality likes different things. The first chat and one hangout each day bring you closer."))
                        NavigationLink(g.party != nil ? tr("Party going on! Go back to it.") : tr("Host a party")) { PartyView() }
                    }
                    if !g.kids.isEmpty || g.babyDue != nil || !g.grownKids.isEmpty {
                        Section {
                            if let countdown = g.babyCountdown() {
                                Text(tr("Baby on the way. \(countdown)"))
                            }
                            ForEach(g.kids) { k in
                                NavigationLink { KidView(id: k.id) } label: { Text(g.describe(k)) }
                                    .accessibilityActions {
                                        Button(tr("Play with \(k.name)")) { store.run { $0.playWith(k.id) } }
                                    }
                            }
                            if !g.kids.isEmpty {
                                Button(tr("Family dinner, \(Family.dinnerFood) \(g.info.food)")) { store.run { $0.familyDinner() } }
                                    .accessibilityHint(g.dinnerCheck() ?? tr("Everyone gets closer: your partner and all your kids."))
                            }
                            ForEach(g.grownKids) { c in
                                NavigationLink { CitizenView(id: c.id) } label: { Text(tr("\(c.name), your grown-up kid, a \(c.role).")) }
                            }
                        } header: {
                            Text(tr("Your family")).accessibilityAddTraits(.isHeader)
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
                                Button(tr("Ask how they're doing")) { store.converse(c.id, .howAreYou) }
                            }
                        }
                    } header: {
                        Text(tr("Residents")).accessibilityAddTraits(.isHeader)
                    }
                }
                .textCase(nil)
                .navigationTitle(tr("People"))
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
                    Text(tr("\(c.name) is a \(c.personality.word) \(c.role).\(c.yourKid == true ? tr(" Your kid, all grown up.") : "")"))
                    if let best = g.bestAt(c) { Text(best) }
                    if g.rivalID == c.id {
                        Text(tr("\(c.name) is your rival. Deal with them on the Town tab, or become friends, 60 of 100, to make peace."))
                    }
                    Text(tr("\(Social.friendshipWord(c)). Friendship \(c.friendship) of 100."))
                    Text(tr("\(c.name) is \(g.mood(c).word) today.\(g.mood(c) == .upset || g.mood(c) == .down ? (c.moodReason.map { " \($0)" } ?? "") : "")"))
                    if g.activePlea?.citizenID == c.id {
                        Button(tr("\(c.name) needs you right now. Go to them.")) { store.showPlea = true }
                    }
                    if let v = g.vote, !v.asked.contains(c.id) {
                        Button(tr("Ask for their vote on \(Laws.name(v.law))")) { store.townHall { $0.lobby(c.id) } }
                    }
                    if g.mood(c) == .down {
                        Button(tr("Ask what's wrong")) { store.cheerUp(c.id) }
                    }
                    if g.canApologize(c) {
                        Button(tr("Say sorry")) { store.apologize(c.id) }
                            .accessibilityHint(tr("Works best after a gift or some time together today."))
                    }
                    if let job = g.workplace(c) {
                        NavigationLink(tr("Works at \(g.name(of: job)). Go there.")) { BuildingDetailView(id: job.id) }
                    }
                    Text(g.knowsFavorite(c) ? tr("Favorite gift: \(gifts[c.favoriteGift].name).") : tr("Favorite gift: you'll find out once you're friends."))
                    if let r = g.request, r.citizenID == c.id {
                        Text(tr("Asking you: \(g.goalText(r.goal))"))
                    }
                }
                if let words = store.lastWords[c.id] {
                    Section {
                        Text(words)
                    } header: {
                        Text(tr("Last conversation")).accessibilityAddTraits(.isHeader)
                    }
                }
                Section {
                    ForEach(g.topics(for: c)) { topic in
                        Button(topic.label) { store.converse(c.id, topic) }
                    }
                } header: {
                    Text(g.talkedToday(c) ? tr("Talk (just chatting now, you already got closer today)") : tr("Talk")).accessibilityAddTraits(.isHeader)
                }
                Section {
                    Button(Activity.walk.label) { store.hangOut(c.id, .walk) }
                    Button(Activity.meal.label) { store.hangOut(c.id, .meal) }
                    Menu {
                        ForEach(1...5, id: \.self) { n in
                            Button(tr("Guess \(n)")) { store.hangOut(c.id, .game, guess: n) }
                        }
                    } label: {
                        Text(Activity.game.label)
                    }
                    .accessibilityHint(tr("\(c.name) thinks of a number from 1 to 5. Guess right for a bigger friendship boost."))
                } header: {
                    Text(g.hungOutToday(c) ? tr("Hang out (done for today)") : tr("Hang out, once a day")).accessibilityAddTraits(.isHeader)
                }
                let known = g.knownFacts(c)
                Section {
                    if known.isEmpty {
                        Text(tr("Nothing yet. Ask about them to learn more."))
                    } else {
                        ForEach(Array(known.enumerated()), id: \.offset) { _, fact in Text(fact) }
                    }
                    if known.count >= 4 {
                        Text(g.dreamCameTrue(c) ? tr("Their dream came true. You built a \(info.building(g.dream(c)).name)!") : tr("Build a \(info.building(g.dream(c)).name) to make their dream come true."))
                    }
                } header: {
                    Text(tr("What you know about \(c.name)")).accessibilityAddTraits(.isHeader)
                }
                Section {
                    ForEach(Array(gifts.enumerated()), id: \.offset) { index, gift in
                        let problem = g.giftCheck(c, index)
                        Button {
                            store.give(c.id, gift: index)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(tr("Give \(gift.name.lowercased())")).font(.headline)
                                Text(tr("Costs \(gift.cost) \(info.coins).\(problem.map { " \($0)" } ?? "")")).font(.subheadline)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                } header: {
                    Text(tr("Gifts, one a day")).accessibilityAddTraits(.isHeader)
                }
                romanceSection(g, c)
            }
            .textCase(nil)
            .navigationTitle(c.name)
            .confirmationDialog(tr("End things with \(c.name)?"), isPresented: $confirmBreakUp, titleVisibility: .visible) {
                Button(tr("End the relationship"), role: .destructive) { store.breakUp(c.id) }
                Button(tr("Stay together"), role: .cancel) {}
            } message: {
                Text(tr("\(c.name) will be sad, and your friendship will drop."))
            }
        } else {
            Text(tr("They moved away."))
        }
    }

    @ViewBuilder
    private func romanceSection(_ g: GameState, _ c: Citizen) -> some View {
        Section {
            switch g.dateAction(c) {
            case .ask:
                Button(tr("Ask \(c.name) on a date")) { store.ask(c.id) }
                    .accessibilityHint(c.friendship < 50 ? tr("Become good friends first, or they will say no.") : tr("The closer you are, the more likely they say yes."))
            case .goOut:
                let places = g.datePlaces()
                if places.isEmpty {
                    Button(tr("Go on a date, \(Social.dateCost) \(g.info.coins)")) { store.goOnDate(c.id, at: nil) }
                        .accessibilityHint(tr("Dates bring you closer. Build a park, restaurant or museum for more places to go."))
                } else {
                    ForEach(places, id: \.self) { place in
                        Button(tr("Date at the \(g.info.building(place).name), \(Social.dateCost) \(g.info.coins)")) { store.goOnDate(c.id, at: place) }
                            .accessibilityHint(tr("Their favorite place makes the date extra special. After a few dates, you can ask to be partners."))
                    }
                }
            case .askPartner:
                Button(tr("Ask \(c.name) to be your partner")) { store.askPartner(c.id) }
            case .none:
                if c.yourKid == true {
                    Text(tr("\(c.name) is your kid. You love them, and they love you."))
                } else if c.romance == .partner {
                    Text(tr("\(c.name) is your partner. Being together makes the whole town a little happier."))
                    Button(tr("Talk about having a baby")) { store.run(about: c.id) { $0.talkAboutBaby() } }
                        .accessibilityHint(g.babyCheck() ?? tr("If \(c.name) says yes, you'll have a baby in \(Family.babyMonths) game months, \(Family.babyDays) days."))
                } else if let other = g.people.first(where: { $0.romance != .none }) {
                    Text(tr("You're with \(other.name)."))
                }
            }
            if c.romance != .none {
                Button(tr("End the relationship"), role: .destructive) { confirmBreakUp = true }
            }
        } header: {
            Text(tr("Romance")).accessibilityAddTraits(.isHeader)
        }
    }
}
