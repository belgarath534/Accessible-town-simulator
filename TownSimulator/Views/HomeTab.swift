import SwiftUI

/// The mayor's own house: rooms to decorate, your family and pet, and guests.
struct HomeTab: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        NavigationStack {
            if let g = store.game {
                let info = g.info
                List {
                    Section {
                        Text("Your home is \(g.cozinessWord), with coziness \(g.coziness). \(effectLine(g))")
                        if g.house.level < Home.maxLevel {
                            let cost = Home.upgradeCost(toLevel: g.house.level + 1)
                            Button {
                                store.run("sfx-build") { $0.upgradeHouse() }
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Move up to a \(Home.levelName(g.house.level + 1, g.theme))").font(.headline)
                                    Text("Costs \(info.describe(cost)).\(nextRoom(g))").font(.subheadline)
                                    Text(g.stock.covers(cost) ? "Can afford." : "Need \(info.describe(g.stock.shortfall(for: cost))) more.")
                                        .font(.subheadline)
                                        .foregroundStyle(g.stock.covers(cost) ? Color.green : Color.orange)
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    } header: {
                        Text("Your \(g.houseName)").accessibilityAddTraits(.isHeader)
                    }

                    Section {
                        ForEach(HomeRoom.allCases, id: \.self) { room in
                            if g.roomOpen(room) {
                                NavigationLink {
                                    RoomView(room: room)
                                } label: {
                                    let items = g.homeItems(in: room)
                                    Text("\(room.name): \(items.filter(g.owns).count) of \(items.count) things")
                                }
                            } else {
                                Text("\(room.name): comes with a \(Home.levelName(room.unlockLevel, g.theme)).")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } header: {
                        Text("Rooms").accessibilityAddTraits(.isHeader)
                    }

                    Section {
                        if let p = g.partner {
                            Text("\(p.name), your partner, lives here with you.")
                        }
                        ForEach(g.kids) { k in
                            NavigationLink { KidView(id: k.id) } label: { Text(g.describe(k)) }
                        }
                        NavigationLink {
                            PetView()
                        } label: {
                            Text(g.pet.map { g.describe($0) } ?? "Adopt a pet, \(Pets.adoptCost) \(info.coins)")
                        }
                    } header: {
                        Text("Who lives here").accessibilityAddTraits(.isHeader)
                    }

                    Section {
                        NavigationLink {
                            InviteView()
                        } label: {
                            Text(g.inviteCheck() ?? "Invite someone over")
                        }
                        if g.house.visits > 0 {
                            Text("\(g.house.visits) \(g.house.visits == 1 ? "guest has" : "guests have") visited so far.").foregroundStyle(.secondary)
                        }
                    } header: {
                        Text("Guests").accessibilityAddTraits(.isHeader)
                    } footer: {
                        Text("Once a day. The cozier your home, the closer you get.")
                    }
                }
                .textCase(nil)
                .navigationTitle("Home")
                .endDayToolbar()
            }
        }
    }

    private func nextRoom(_ g: GameState) -> String {
        HomeRoom.allCases.first { $0.unlockLevel == g.house.level + 1 }.map { " Adds a \($0.name.lowercased())." } ?? ""
    }

    private func effectLine(_ g: GameState) -> String {
        let c = g.coziness
        if c >= 60 { return "Everyone at home is happier, and the whole town talks about it." }
        if c >= 20 { return "A cozy home brings you and your family closer every day." }
        return "Buy things for your rooms to make it cozier. A cozy home brings your family closer."
    }
}

struct RoomView: View {
    @EnvironmentObject var store: GameStore
    let room: HomeRoom

    var body: some View {
        if let g = store.game {
            let info = g.info
            List {
                Section {
                    ForEach(g.homeItems(in: room)) { item in
                        if g.owns(item) {
                            Text("\(item.name). In your home.")
                        } else {
                            Button {
                                store.run("sfx-build") { $0.buyHomeItem(item.id) }
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Buy \(item.name.lowercased())").font(.headline)
                                    Text("\(info.describe(item.cost)). Coziness plus \(item.cozy).").font(.subheadline)
                                }
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityHint(g.stock.covers(item.cost) ? "" : "Need \(info.describe(g.stock.shortfall(for: item.cost))) more.")
                        }
                    }
                } header: {
                    Text("You have \(info.describe(g.stock))").accessibilityAddTraits(.isHeader)
                }
            }
            .textCase(nil)
            .navigationTitle(room.name)
            .endDayToolbar()
        }
    }
}

struct InviteView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if let g = store.game {
            List {
                if let problem = g.inviteCheck() {
                    Text(problem)
                } else {
                    ForEach(g.guestsYouCanInvite.sorted { $0.friendship > $1.friendship }) { c in
                        Button("\(c.name), the \(c.personality.word) \(c.role). Friendship \(c.friendship).") {
                            store.run(about: c.id) { $0.inviteOver(c.id) }
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("Invite someone over")
        }
    }
}
