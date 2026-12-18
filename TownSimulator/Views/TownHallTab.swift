import SwiftUI

/// Your office as mayor: building, buildings, vehicles, money, power and food, jobs and laws, all in one place.
struct TownHallTab: View {
    @EnvironmentObject var store: GameStore

    enum Room: String, Hashable { case build, buildings, vehicles, money, supplies, jobs, laws, court }

    var body: some View {
        NavigationStack(path: $store.hallPath) {
            if let g = store.game {
                let e = store.economy
                let info = g.info
                List {
                    Section {
                        Text("Welcome to your office, Mayor. \(info.describe(g.stock)). \(g.population) \(info.people), \(Int(g.happiness)) percent happy.")
                        if g.hasTownHall {
                            Text("Your \(info.building(.townHall).name) is built, so people take you more seriously when you ask for their vote.")
                                .foregroundStyle(.secondary)
                        }
                    }
                    Section {
                        room(.build, "Build", "Land: \(g.buildings.count) of \(g.landLimit) used. Build homes, work, services and more.")
                        room(.buildings, "Your buildings", "\(g.buildings.count) buildings, \(g.buildings.filter { $0.isBusy }.count) being worked on. Go inside, upgrade and hire.")
                        room(.vehicles, "Vehicles", "\(g.vehicles.count) vehicles. \(capitalized(info.garageWord)): \(g.vehicles.count) of \(g.garageSlots) used.")
                    } header: {
                        Text("Building").accessibilityAddTraits(.isHeader)
                    }
                    Section {
                        room(.money, "Money and taxes", "\(e.net.coins >= 0 ? "+" : "")\(e.net.coins) \(info.coins) a day. Taxes are \(g.taxRate.word).")
                        room(.supplies, "Power and food", supplyLine(g, e))
                        room(.jobs, "Jobs", "\(e.employed) working, \(e.unemployed) without work, \(g.understaffed(e).count) buildings short of workers.")
                        room(.laws, "Laws and votes", lawsLine(g))
                        room(.court, "Court", g.courtFile.map { "A case is waiting: \($0.title)." } ?? "No cases right now. \(g.casesJudged ?? 0) judged so far.")
                    } header: {
                        Text("Running the town").accessibilityAddTraits(.isHeader)
                    }
                }
                .textCase(nil)
                .navigationTitle(g.hasTownHall ? info.building(.townHall).name : "Town Hall")
                .navigationDestination(for: Room.self) { r in
                    switch r {
                    case .build: BuildScreen()
                    case .buildings: BuildingsScreen()
                    case .vehicles: VehiclesScreen()
                    case .money: MoneyScreen()
                    case .supplies: SuppliesScreen()
                    case .jobs: JobsScreen()
                    case .laws: LawsScreen()
                    case .court: CourtScreen()
                    }
                }
                .endDayToolbar()
            }
        }
    }

    private func room(_ r: Room, _ title: String, _ detail: String) -> some View {
        NavigationLink(value: r) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func supplyLine(_ g: GameState, _ e: Economy) -> String {
        let power = e.energyShort ? "Short \(e.energyUsed - e.energyMade) \(g.info.energy)" : "\(e.energyMade - e.energyUsed) \(g.info.energy) to spare"
        let food = g.foodDaysLeft(e).map { "\(g.info.food) runs out in about \(g.days(max(1, $0)))" } ?? "\(g.info.food) is fine"
        return "\(power). \(food.prefix(1).uppercased() + food.dropFirst())."
    }

    private func lawsLine(_ g: GameState) -> String {
        if let v = g.vote { return "Voting on \(Laws.name(v.law)), ends in \(g.days(max(1, v.endsDay - g.day)))." }
        let count = LawID.allCases.filter { g.law($0) }.count
        return count == 0 ? "No laws yet. Write one and let people vote." : "\(count) \(count == 1 ? "law" : "laws") in force."
    }
}

struct MoneyScreen: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        if let g = store.game {
            let e = store.economy
            let info = g.info
            let b = g.budget(e)
            List {
                Section {
                    Text("You have \(g.stock.coins) \(info.coins). Each day: \(b.income.reduce(0) { $0 + $1.amount }) in, \(b.costs.reduce(0) { $0 + $1.amount }) out, so \(e.net.coins >= 0 ? "+" : "")\(e.net.coins) \(info.coins).")
                }
                Section {
                    ForEach(TaxRate.allCases, id: \.self) { rate in
                        Button {
                            store.setTaxes(rate)
                        } label: {
                            HStack {
                                Text("\(rate.word.capitalized) taxes")
                                Spacer()
                                if g.taxRate == rate { Image(systemName: "checkmark") }
                            }
                        }
                        .accessibilityAddTraits(g.taxRate == rate ? .isSelected : [])
                        .accessibilityHint(taxHint(rate))
                    }
                } header: {
                    Text("Taxes").accessibilityAddTraits(.isHeader)
                } footer: {
                    Text("Taxes bring in \(e.taxes) \(info.coins) a day right now.")
                }
                Section {
                    ForEach(b.income) { line in Text("\(line.name): +\(line.amount)") }
                } header: {
                    Text("Money in, each day").accessibilityAddTraits(.isHeader)
                }
                Section {
                    if b.costs.isEmpty { Text("Nothing to pay.") }
                    ForEach(b.costs) { line in Text("\(line.name): -\(line.amount)") }
                } header: {
                    Text("Money out, each day").accessibilityAddTraits(.isHeader)
                }
            }
            .textCase(nil)
            .navigationTitle("Money and taxes")
            .endDayToolbar()
        }
    }

    private func taxHint(_ r: TaxRate) -> String {
        switch r {
        case .low: return "Less money, happier people."
        case .normal: return "The usual."
        case .high: return "Half again as much tax money, but people are less happy."
        }
    }
}

struct SuppliesScreen: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        if let g = store.game {
            let e = store.economy
            let info = g.info
            let power = g.powerList(e)
            List {
                Section {
                    Text("Making \(e.energyMade), using \(e.energyUsed). " + (e.energyShort ? "You need \(e.energyUsed - e.energyMade) more. Build or upgrade a \(info.building(.energyMaker).name), or hire workers there." : "\(e.energyMade - e.energyUsed) to spare."))
                    ForEach(power.makers, id: \.0.id) { b, n in Text("\(g.name(of: b)) makes \(n)") }
                } header: {
                    Text(capitalized(info.energy)).accessibilityAddTraits(.isHeader)
                }
                Section {
                    ForEach(power.users.prefix(12), id: \.0.id) { b, n in Text("\(g.name(of: b)) uses \(n)") }
                } header: {
                    Text("Biggest \(info.energy) users").accessibilityAddTraits(.isHeader)
                }
                Section {
                    Text("You have \(g.stock.food). Making \(e.made.food), eating \(e.foodEaten) a day. " + (g.foodDaysLeft(e).map { "At this pace it runs out in about \(g.days(max(1, $0)))." } ?? "That's enough."))
                    ForEach(g.foodList(e), id: \.0.id) { b, n in Text("\(g.name(of: b)) makes \(n)") }
                } header: {
                    Text(capitalized(info.food)).accessibilityAddTraits(.isHeader)
                }
            }
            .textCase(nil)
            .navigationTitle("Power and food")
            .endDayToolbar()
        }
    }
}

struct JobsScreen: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        if let g = store.game {
            let e = store.economy
            let short = g.understaffed(e)
            List {
                Section {
                    Text("\(e.jobs) jobs for \(g.population) \(g.info.people). \(e.employed) working, \(e.unemployed) without work.")
                    if e.unemployed > 0 {
                        Text("To give more people work, add a shift in a workplace (go inside it from Your buildings) or build more work buildings.")
                            .foregroundStyle(.secondary)
                    }
                }
                Section {
                    if short.isEmpty { Text("Every building has all its workers.") }
                    ForEach(short, id: \.0.id) { b, have, need in
                        Button {
                            store.toggleHireFirst(b.id)
                        } label: {
                            Text("\(g.name(of: b)): \(have) of \(need) workers.\(b.hireFirst == true ? " Gets workers first." : "")")
                        }
                        .accessibilityHint(b.hireFirst == true ? "Let it wait its turn again." : "Give this building workers before the others.")
                    }
                } header: {
                    Text("Short of workers").accessibilityAddTraits(.isHeader)
                } footer: {
                    Text("Workers go to food and power first. Tap a building to put it first in line.")
                }
            }
            .textCase(nil)
            .navigationTitle("Jobs")
            .endDayToolbar()
        }
    }
}

struct LawsScreen: View {
    var body: some View {
        List { TownHallSection() }
            .textCase(nil)
            .navigationTitle("Laws and votes")
            .endDayToolbar()
    }
}
fileprivate func capitalized(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

struct CourtScreen: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        if let g = store.game {
            List {
                if let f = g.courtFile {
                    Section {
                        Text(g.fillCase(f.claim))
                        Text(g.fillCase(f.defense))
                    } header: {
                        Text("The case of \(f.title)").accessibilityAddTraits(.isHeader)
                    }
                    Section {
                        ForEach(Ruling.allCases, id: \.self) { r in
                            Button(g.rulingLabel(r)) { store.run("sfx-good") { $0.judge(r) } }
                                .accessibilityHint(g.rulingHint(r))
                        }
                    } header: {
                        Text("Your ruling").accessibilityAddTraits(.isHeader)
                    }
                } else {
                    Section {
                        Text("No cases right now. When residents can't agree, they'll bring it here.")
                        if let r = g.lastRuling { Text(r) }
                    }
                }
            }
            .textCase(nil)
            .navigationTitle("Court")
            .endDayToolbar()
        }
    }
}
