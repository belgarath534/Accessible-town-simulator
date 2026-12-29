import SwiftUI

// MARK: - Emergency

/// A disaster is happening. Turn by turn, never against a clock.
struct DisasterView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            if let g = store.game, let d = g.activeDisaster {
                List {
                    Section {
                        Text(g.disasterStatus(d))
                    } header: {
                        Text(g.disasterKind(d).title).accessibilityAddTraits(.isHeader)
                    }
                    Section {
                        ForEach(g.disasterMoves(d)) { m in
                            let problem = g.moveCheck(m, d)
                            Button {
                                store.disasterMove(m)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(g.moveLabel(m, d)).font(.headline)
                                    Text(problem ?? g.moveHint(m)).font(.subheadline)
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    } header: {
                        Text(d.step == .respond ? tr("How do you respond?") : d.step == .rescue ? tr("Who do you save first?") : tr("What now?"))
                            .accessibilityAddTraits(.isHeader)
                    }
                    Section {
                        Button(tr("Decide later today")) { dismiss() }
                            .accessibilityHint(tr("It's on the Town tab. If nobody decides before the day ends, it goes badly."))
                    }
                }
                .navigationTitle(tr("Emergency"))
                .navigationBarTitleDisplayMode(.inline)
            } else {
                List {
                    Text(store.lastMessage)
                    Button(tr("Close")) { dismiss() }
                }
                .navigationTitle(tr("It's over"))
            }
        }
    }
}

// MARK: - Your kid

struct KidView: View {
    @EnvironmentObject var store: GameStore
    let id: Int
    @State private var newName = ""

    var body: some View {
        if let g = store.game, let k = g.kid(id) {
            let stage = g.stage(k)
            List {
                Section {
                    Text(g.describe(k))
                    Text(tr("\(k.name) is a \(k.personality.word) \(stage.word)."))
                    if stage != .grownUp {
                        let left = Family.grownAge - g.age(k)
                        Text(tr("Grows up in \(g.days(max(1, left)))."))
                    }
                }
                Section {
                    Button(tr("Play with \(k.name)")) { store.run { $0.playWith(id) } }
                        .accessibilityHint(k.lastPlay == g.day ? tr("Already played today.") : tr("Once a day. Brings you closer."))
                    if stage == .baby || stage == .kid {
                        Button(tr("Read a bedtime story")) { store.run { $0.readStory(id) } }
                            .accessibilityHint(k.lastStory == g.day ? tr("Already read one today.") : tr("They learn a little, and sleep well."))
                    }
                    if stage == .kid || stage == .teen {
                        Button(tr("Help with homework")) { store.run { $0.helpHomework(id) } }
                            .accessibilityHint(g.homeworkCheck(k) ?? tr("They learn a lot. Kids who study get good jobs when they grow up."))
                    }
                    Button(tr("Family dinner, \(Family.dinnerFood) \(g.info.food)")) { store.run { $0.familyDinner() } }
                        .accessibilityHint(g.dinnerCheck() ?? tr("Everyone gets closer."))
                } header: {
                    Text(tr("Together")).accessibilityAddTraits(.isHeader)
                }
                Section {
                    TextField(k.name, text: $newName)
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel(tr("New name"))
                    Button(tr("Change name")) {
                        store.run { $0.renameKid(id, to: newName) }
                        newName = ""
                    }
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                } header: {
                    Text(tr("Name")).accessibilityAddTraits(.isHeader)
                }
            }
            .textCase(nil)
            .navigationTitle(k.name)
        } else {
            Text(tr("All grown up! Find them with the other residents."))
        }
    }
}

// MARK: - Your pet

struct PetView: View {
    @EnvironmentObject var store: GameStore
    @State private var kind = 0
    @State private var name = ""

    var body: some View {
        if let g = store.game {
            List {
                if let p = g.pet {
                    Section {
                        Text(g.describe(p))
                    }
                    Section {
                        Button(tr("Feed \(p.name), \(Pets.foodPerMeal) \(g.info.food)")) { store.run { $0.feedPet() } }
                            .accessibilityHint(p.lastFed == g.day ? tr("Already fed today.") : tr("Every day, or they get sad."))
                        Button(tr("Pet \(p.name)")) { store.run { $0.petThePet() } }
                        Button(tr("Go for a walk")) { store.run { $0.walkPet() } }
                            .accessibilityHint(p.lastWalk == g.day ? tr("Already walked today.") : tr("You might bump into someone, and make a friend a little closer."))
                        Button(p.tricks >= Pets.tricks.count ? tr("Knows every trick") : tr("Teach a trick: \(Pets.tricks[p.tricks])")) { store.run { $0.teachTrick() } }
                            .accessibilityHint(tr("Once a day. Works better the more they love you."))
                    } header: {
                        Text(tr("Together")).accessibilityAddTraits(.isHeader)
                    }
                } else {
                    Section {
                        Text(tr("Adopt a pet for \(Pets.adoptCost) \(g.info.coins). They follow you everywhere, even into buildings, and people love them. Feed them every day."))
                        Picker(tr("Kind"), selection: $kind) {
                            ForEach(0..<2, id: \.self) { i in Text(Pets.kinds(g.theme)[i].capitalized).tag(i) }
                        }
                        .pickerStyle(.inline)
                        TextField(tr("Name, like \(Pets.names[(g.day + kind) % Pets.names.count])"), text: $name)
                            .textInputAutocapitalization(.words)
                            .accessibilityLabel(tr("Pet name"))
                            .accessibilityHint(tr("Leave it empty for \(Pets.names[(g.day + kind) % Pets.names.count])."))
                        Button(tr("Adopt")) { store.run { $0.adoptPet(kind: kind, name: name) } }
                            .font(.headline)
                    } header: {
                        Text(tr("Adopt a pet")).accessibilityAddTraits(.isHeader)
                    }
                }
            }
            .textCase(nil)
            .navigationTitle(g.pet?.name ?? tr("Adopt a pet"))
        }
    }
}

// MARK: - The town next door

struct NeighborView: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        if let g = store.game, let n = g.neighbor {
            List {
                Section { Text(g.describe(n)) }
                Section {
                    Button(tr("Visit \(n.name)")) { store.run { $0.neighborAct(.visit) } }
                        .accessibilityHint(g.neighborCheck(.visit) ?? tr("Brings you closer. One visit or gift a day."))
                    Button(tr("Send a gift, \(Neighbors.giftCost) \(g.info.coins)")) { store.run("sfx-coin") { $0.neighborAct(.gift) } }
                        .accessibilityHint(g.neighborCheck(.gift) ?? tr("Brings you a lot closer."))
                    if !n.pact {
                        Button(tr("Become sister towns")) { store.run("sfx-levelup") { $0.signPact() } }
                            .accessibilityHint(g.pactCheck() ?? tr("Better trades and gifts now and then."))
                    }
                } header: {
                    Text(tr("Friendship")).accessibilityAddTraits(.isHeader)
                }
                Section {
                    ForEach(Array(g.neighborDeals().enumerated()), id: \.offset) { i, deal in
                        Button(tr("Trade \(g.info.describe(deal.give)) for \(g.info.describe(deal.get))")) { store.run("sfx-coin") { $0.neighborTrade(i) } }
                            .accessibilityHint(g.neighborTradeCheck(i) ?? tr("One trade a day. Deals change daily."))
                    }
                } header: {
                    Text(tr("Trade")).accessibilityAddTraits(.isHeader)
                }
                Section {
                    Button(g.contestReadyIn > 0 ? tr("Next contest in \(g.days(g.contestReadyIn))") : tr("Challenge \(n.name) to a contest")) {
                        store.run("sfx-levelup") { $0.holdContest() }
                    }
                    .accessibilityHint(tr("Bigger, happier towns with better buildings usually win. Winning brings a prize."))
                    Text(tr("Your town's score: about \(g.townScore). Theirs: about \(n.population * 3 / 2 + n.happiness * 2)."))
                } header: {
                    Text(tr("Friendly contest, every \(Neighbors.contestEvery) days")).accessibilityAddTraits(.isHeader)
                }
            }
            .textCase(nil)
            .navigationTitle(n.name)
        } else {
            Text(tr("No neighbor yet. Grow your town to meet one."))
        }
    }
}

// MARK: - The daily paper

struct PaperView: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        if let g = store.game {
            List {
                ForEach(g.newspaper()) { section in
                    Section {
                        ForEach(Array(section.lines.enumerated()), id: \.offset) { _, line in Text(line) }
                    } header: {
                        Text(section.title).accessibilityAddTraits(.isHeader)
                    }
                }
            }
            .textCase(nil)
            .navigationTitle(g.paperName)
        }
    }
}
