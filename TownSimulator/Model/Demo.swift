import Foundation

/// A busy, good-looking town for App Store screenshots. Never saved over a real town.
extension GameState {
    static func demo() -> GameState {
        var g = GameState(theme: .city, townName: tr("Riverside"), seed: 2026)
        g.townLevel = 4
        g.population = 96
        g.happiness = 78
        g.landPurchases = 4
        g.day = 41
        g.realMonth = 12
        g.lastSeason = .winter
        let plan: [(BuildingKind, Int)] = [
            (.apartment, 3), (.apartment, 2), (.apartment, 2), (.house, 2), (.foodMaker, 3), (.foodMaker, 2),
            (.materialMaker, 2), (.energyMaker, 3), (.energyMaker, 3), (.energyMaker, 3), (.energyMaker, 2), (.market, 2), (.park, 2), (.clinic, 1),
            (.school, 1), (.garage, 2), (.restaurant, 2), (.museum, 1), (.library, 1), (.townHall, 1),
            (.theater, 1), (.stadium, 1), (.fireStation, 1),
        ]
        for (kind, level) in plan {
            let b = g.addBuilding(kind, daysLeft: 0)
            if let i = g.buildings.firstIndex(where: { $0.id == b.id }) { g.buildings[i].level = level }
        }
        if let i = g.buildings.firstIndex(where: { $0.kind == .foodMaker }) { g.buildings[i].shifts = 2 }
        _ = g.addBuilding(.hotel, daysLeft: 2)
        for kind in [VehicleKind.transport, .hauler, .trader] {
            g.vehicles.append(Vehicle(id: g.nextID, kind: kind, nickname: g.info.vehicleNicknames[g.vehicles.count]))
            g.nextID += 1
        }
        g.stock = Resources(coins: 1840, food: 260, materials: 410)
        _ = g.updateCitizens()
        if var list = g.citizens {
            for i in list.indices {
                list[i].friendship = [92, 74, 66, 58, 45, 81, 33, 50, 62, 27, 70, 40][i % 12]
                list[i].mood = [Mood.great, .good, .okay, .good, .down, .good][i % 6]
                list[i].lastTalk = i % 3 == 0 ? g.day : g.day - 1
            }
            if let p = list.firstIndex(where: { $0.name == "Priya" }) {
                list[p].romance = .partner
                list[p].friendship = 96
                list[p].dates = 7
                list[p].factsKnown = 6
                list[p].mood = .great
            }
            if let d = list.firstIndex(where: { $0.name == "Maya" }) { list[d].moodReason = tr("Work was terrible today.") }
            g.citizens = list
        }
        g.researched = [.farming, .power]
        g.laws = [.petFriendly]
        g.vote = Vote(law: .weekendFestivals, endsDay: g.day + 1)
        g.lastElection = 30
        g.achievements = [.builder, .growingUp, .bestFriend, .butterflies, .happilyEverAfter, .partyAnimal, .lawmaker]
        g.deliveries = [Delivery(country: tr("Brazil"), goods: tr("coffee and tropical fruit"), gives: Resources(food: 160), happiness: 0, arrivesDay: g.day + 2)]
        g.request = ResidentRequest(resident: tr("Leo"), role: "musician", goal: .build(.park, baseline: 2),
                                    reward: Resources(coins: 180, materials: 50))
        g.home = MayorHome(level: 3, owned: ["sofa", "fireplace", "rug", "table", "espresso", "bed", "flowers", "lights", "skyline"], lastVisit: nil, visits: 6)
        g.questsDone = ["traveler", "fence"]
        if let leo = g.people.first(where: { $0.name != "Priya" }) {
            g.quest = QuestProgress(id: "box", step: 0, started: g.day, resident: leo.id)
        }
        let others = g.people.filter { $0.name != "Priya" }
        if others.count >= 3 {
            g.courtCase = CourtCase(id: "goat", plaintiff: others[1].id, defendant: others[2].id, day: g.day)
            g.phone = [
                PhoneText(id: 9001, from: others[0].name, citizenID: others[0].id, day: g.day,
                          text: tr("Want to grab lunch at the \(g.info.building(.restaurant).name) today?"),
                          replies: [PhoneReply(label: tr("Sure, my treat, 10 dollars"), result: ""), PhoneReply(label: tr("Can't today, sorry"), result: "")]),
            ]
            if let p = g.partner {
                g.phone?.append(PhoneText(id: 9002, from: p.name, citizenID: p.id, day: g.day, text: tr("Thinking about you. Dinner tonight?"),
                                          replies: [PhoneReply(label: tr("Can't wait"), result: ""), PhoneReply(label: tr("Working late, sorry"), result: "")]))
            }
        }
        g.reports = [DayReport(day: g.day, summary: tr("Day 41, winter. 1840 dollars, up 96."), lines: [
            tr("Snow day! Kids built snowmen and everyone had hot cocoa."),
            tr("A big delivery from Japan arrived by cargo plane! Electronics and strong steel: 140 steel."),
            tr("Priya stopped by just to give you a hug. They're in a great mood."),
            tr("The vote on Weekend festivals ends tomorrow."),
        ])]
        return g
    }
}
