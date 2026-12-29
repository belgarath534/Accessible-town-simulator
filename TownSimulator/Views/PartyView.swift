import SwiftUI

/// Plan a party and pick who comes. While it's going, dance, toast, play games, or send someone home.
struct PartyView: View {
    @EnvironmentObject var store: GameStore
    @State private var invited: Set<Int> = []

    var body: some View {
        if let g = store.game {
            List {
                if g.party != nil { going(g) } else { planning(g) }
            }
            .textCase(nil)
            .navigationTitle(g.party != nil ? tr("Party") : tr("Host a party"))
        }
    }

    // MARK: Planning

    @ViewBuilder
    private func planning(_ g: GameState) -> some View {
        let info = g.info
        let list = g.people.sorted { $0.friendship > $1.friendship }
        Section {
            Text(tr("Throw a party at your place. You pick who comes. Guests get closer to you, but friends you leave out might feel hurt. Costs \(Parties.baseCost) \(info.coins) plus \(Parties.costPerGuest) for each guest."))
            let problem = g.partyCheck(guests: invited.count)
            Button {
                store.startParty(Array(invited))
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tr("Start the party with \(invited.count) \(invited.count == 1 ? tr("guest") : tr("guests"))")).font(.headline)
                    Text(tr("Costs \(Parties.cost(guests: invited.count)) \(info.coins). \(problem ?? tr("Ready!"))")).font(.subheadline)
                }
            }
            .accessibilityElement(children: .combine)
            Button(tr("Invite everyone")) { invited = Set(list.map(\.id)) }
            Button(tr("Invite only friends")) { invited = Set(list.filter { $0.friendship >= 40 || $0.romance != .none }.map(\.id)) }
            Button(tr("Invite nobody")) { invited = [] }
        } header: {
            Text(tr("Your party")).accessibilityAddTraits(.isHeader)
        }
        Section {
            ForEach(list) { c in
                Toggle(isOn: Binding(get: { invited.contains(c.id) }, set: { on in
                    if on { invited.insert(c.id) } else { invited.remove(c.id) }
                })) {
                    Text(tr("\(c.name), the \(c.personality.word) \(c.role). \(Social.friendshipWord(c))."))
                }
            }
        } header: {
            Text(tr("Guest list, \(invited.count) invited")).accessibilityAddTraits(.isHeader)
        }
    }

    // MARK: During the party

    @ViewBuilder
    private func going(_ g: GameState) -> some View {
        let p = g.party!
        let info = g.info
        Section {
            Text(tr("\(Parties.funWord(p.fun)). \(p.guests.count) guests."))
            Button(p.toasted ? tr("Give a toast (done)") : tr("Give a toast")) { store.partyAct { $0.toast() } }
            Button(p.fed ? tr("Serve food (everyone's full)") : tr("Serve food, \(g.partyFoodCost) \(info.food)")) { store.partyAct { $0.serveFood() } }
            Button(p.games >= Parties.maxGames ? tr("Play a party game (worn out)") : tr("Play a party game")) { store.partyAct { $0.partyGame() } }
            Button(tr("End the party")) { store.partyAct { $0.endParty() } }
                .accessibilityHint(tr("Guests go home and you get closer to everyone who stayed. Ending the day also ends the party."))
        } header: {
            Text(tr("Party")).accessibilityAddTraits(.isHeader)
        }
        if let words = store.lastPartyLine {
            Section {
                Text(words)
            } header: {
                Text(tr("What just happened")).accessibilityAddTraits(.isHeader)
            }
        }
        Section {
            ForEach(g.guests()) { c in
                let danced = p.danced.contains(c.id)
                Button(danced ? tr("\(c.name), danced already") : tr("Dance with \(c.name)")) {
                    store.partyAct { $0.danceWith(c.id) }
                }
                .accessibilityActions {
                    Button(tr("Send \(c.name) home")) { store.partyAct { $0.sendHome(c.id) } }
                }
                .accessibilityHint(tr("Swipe up or down to send them home."))
            }
            NavigationLink(tr("Talk to a guest")) { PeopleListAtParty() }
        } header: {
            Text(tr("Guests")).accessibilityAddTraits(.isHeader)
        }
    }
}

/// Opens a guest's page to talk, give a gift and the rest.
private struct PeopleListAtParty: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        if let g = store.game {
            List(g.guests()) { c in
                NavigationLink("\(c.name). \(Social.friendshipWord(c)).") { CitizenView(id: c.id) }
            }
            .navigationTitle(tr("Guests"))
        }
    }
}
