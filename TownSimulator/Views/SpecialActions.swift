import SwiftUI

/// What you can do inside a school, a shop or a park.
struct SpecialActions: View {
    @EnvironmentObject var store: GameStore
    let kind: BuildingKind

    var body: some View {
        if let g = store.game {
            switch kind {
            case .school: research(g)
            case .market:
                trading(g)
                DeliveriesSection()
            case .park: festival(g)
            case .townHall: TownHallSection()
            case .airport: DeliveriesSection()
            default: EmptyView()
            }
        }
    }

    @ViewBuilder
    private func research(_ g: GameState) -> some View {
        let info = g.info
        Section {
            if let job = g.researching {
                Text("Researching \(Social.researchName(job.id, info)). Done in \(g.days(job.daysLeft)).")
            }
            ForEach(ResearchID.allCases, id: \.self) { r in
                let cost = Social.researchCost(r)
                let problem = g.researchCheck(r)
                Button {
                    store.startResearch(r)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Social.researchName(r, info)).font(.headline)
                        Text(Social.researchAbout(r, info)).font(.subheadline)
                        Text(g.has(r) ? "Done." : "Costs \(cost.coins) \(info.coins), takes \(g.days(cost.days)).\(problem.map { " \($0)" } ?? "")")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        } header: {
            Text("Research").accessibilityAddTraits(.isHeader)
        } footer: {
            Text("One project at a time. A \(info.building(.museum).name) and a \(info.building(.library).name) each make research a day faster.")
        }
    }

    @ViewBuilder
    private func trading(_ g: GameState) -> some View {
        let info = g.info
        Section {
            Text("\(g.tradesLeft) trades left today. Each \(info.building(.market).name) gives one trade a day.")
            ForEach(Trade.allCases, id: \.self) { t in
                Button(Social.tradeText(t, info).label) { store.trade(t) }
            }
        } header: {
            Text("Trade").accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder
    private func festival(_ g: GameState) -> some View {
        let info = g.info
        Section {
            if g.festivalReadyIn > 0 {
                Text("Next festival possible in \(g.days(g.festivalReadyIn)).")
            } else {
                Button("Hold a festival, \(Social.festivalCost) \(info.coins)") { store.holdFestival() }
                    .accessibilityHint("Happiness goes up for 3 days, and every resident likes you a little more.")
            }
        } header: {
            Text("Festival").accessibilityAddTraits(.isHeader)
        }
    }
}

/// Laws, votes and elections, inside the town hall.
struct TownHallSection: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        if let g = store.game {
            let info = g.info
            if let v = g.vote {
                let t = g.tally(v)
                Section {
                    Text("Voting on \(Laws.name(v.law)). Ends in \(g.days(max(1, v.endsDay - g.day))). Right now: \(t.yes) yes, \(t.no) no.")
                    Button(v.lawyer ? "Lawyer hired" : "Hire a lawyer, \(Laws.lawyerCost(g.townLevel)) \(info.coins)") { store.townHall { $0.hireLawyer() } }
                        .accessibilityHint("A lawyer nudges everyone a little toward yes.")
                    Button("Pull it from the vote") { store.townHall { $0.cancelVote() } }
                } header: {
                    Text("The vote").accessibilityAddTraits(.isHeader)
                }
                Section {
                    ForEach(g.people.sorted { g.support($0, for: v.law, vote: v) < g.support($1, for: v.law, vote: v) }) { c in
                        let yes = g.support(c, for: v.law, vote: v) > 0
                        let asked = v.asked.contains(c.id)
                        Button {
                            store.townHall { $0.lobby(c.id) }
                        } label: {
                            Text("\(c.name), the \(c.personality.word) \(c.role). Leaning \(yes ? "yes" : "no").\(asked ? " Already asked." : "")")
                        }
                        .accessibilityHint(asked ? "" : "Ask for their vote.")
                    }
                } header: {
                    Text("Ask for votes, once each").accessibilityAddTraits(.isHeader)
                }
            } else {
                Section {
                    ForEach(LawID.allCases.filter { !g.law($0) }) { l in
                        Button {
                            store.townHall { $0.propose(l) }
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Propose \(Laws.name(l))").font(.headline)
                                Text(Laws.about(l, info)).font(.subheadline)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                } header: {
                    Text("Write a law").accessibilityAddTraits(.isHeader)
                }
            }
            Section {
                if g.lawsInForce.isEmpty { Text("No laws yet.") }
                ForEach(g.lawsInForce) { l in
                    Button {
                        store.townHall { $0.repeal(l) }
                    } label: {
                        Text("\(Laws.name(l)). \(Laws.about(l, info))")
                    }
                    .accessibilityHint("Double tap to cancel this law.")
                }
                if store.electionsOn {
                    Text("Next election in \(g.days(max(1, g.nextElection - g.day))). \(g.people.filter { g.votesForYou($0) }.count) of \(g.people.count) would vote for you today.")
                }
            } header: {
                Text("Laws in force").accessibilityAddTraits(.isHeader)
            }
            if let words = store.lastHallLine {
                Section { Text(words) } header: { Text("Last news from the hall").accessibilityAddTraits(.isHeader) }
            }
        }
    }
}

/// Big deliveries from countries around the world.
struct DeliveriesSection: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        if let g = store.game {
            let info = g.info
            Section {
                ForEach(g.deliveriesOnTheWay, id: \.country) { d in
                    Text("On the way from \(d.country): \(info.describe(d.gives)). Arrives in \(g.days(max(1, d.arrivesDay - g.day))).")
                }
                ForEach(g.countriesToday(), id: \.self) { i in
                    let c = Deliveries.countries[i]
                    let o = g.offer(i)
                    let problem = g.orderCheck(i)
                    Button {
                        store.order(i)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(c.name): \(c.goods)").font(.headline)
                            Text("Brings \(info.describe(o.gives))\(c.happiness > 0 ? " and some treats everyone loves" : ""). Costs \(o.cost) \(info.coins). Takes \(g.days(o.days)). \(problem ?? "Can order.")").font(.subheadline)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text("Big deliveries from around the world").accessibilityAddTraits(.isHeader)
            } footer: {
                Text("Different countries sell each day. An \(info.building(.airport).name) makes deliveries a day faster and lets you have two on the way.")
            }
        }
    }
}
