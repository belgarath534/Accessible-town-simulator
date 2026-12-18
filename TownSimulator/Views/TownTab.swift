import SwiftUI

/// How the town is doing, today's news, and the button to end the day.
struct TownTab: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        NavigationStack {
            if let g = store.game {
                let e = store.economy
                let info = g.info
                List {
                    Section {
                        Button {
                            store.endDay()
                        } label: {
                            Label("End day \(g.day)", systemImage: "moon.zzz.fill")
                                .font(.title3.bold())
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 6)
                        }
                        .accessibilityHint("Your town works, eats and grows overnight. You can also two-finger double-tap anywhere.")
                        if !g.deliveriesOnTheWay.isEmpty {
                            Text(g.deliveriesOnTheWay.map { "Delivery from \($0.country) arrives in \(g.days(max(1, $0.arrivesDay - g.day)))." }.joined(separator: " "))
                        }
                        if g.landmarkBuilt {
                            Text("You built the \(info.building(.landmark).name). You won! Keep playing as long as you like.")
                        }
                    } header: {
                        Text("\(g.townName), a \(g.levelName). Day \(g.day), \(g.season.name.lowercased()).")
                            .accessibilityAddTraits(.isHeader)
                    }

                    todaySection(g)

                    Section {
                        row("\(capitalized(info.coins)): \(g.stock.coins)", store.trend(e.net.coins))
                        row("\(capitalized(info.food)): \(g.stock.food)", foodLine(g, e))
                        row("\(capitalized(info.materials)): \(g.stock.materials)", store.trend(e.net.materials))
                        row("\(capitalized(info.energy)): using \(e.energyUsed) of \(e.energyMade)",
                            e.energyShort ? "Not enough. Everything works slower. Build a \(info.building(.energyMaker).name)." : "\(e.energyMade - e.energyUsed) to spare")
                    } header: {
                        Text("Supplies").accessibilityAddTraits(.isHeader)
                    }

                    Section {
                        row("\(capitalized(info.people)): \(g.population)", "Homes for \(e.housing). Jobs for \(e.jobs). \(e.unemployed) without work.\(e.unemployed > 5 ? " Enter a workplace in Your buildings, in the Town Hall and add a shift for more jobs." : "")")
                        row("Happiness: \(g.happinessWord(g.happiness)), \(Int(g.happiness)) percent", happinessLine(g, e))
                        if let need = g.nextLevelPopulation {
                            row("Next level: \(info.levelName(g.townLevel + 1))", "At \(need) \(info.people). \(max(0, need - g.population)) to go.")
                        } else {
                            row("Top level reached", "\(g.townName) is as big as a town can grow. Keep upgrading and buying land.")
                        }
                        if g.townLevel >= Catalog.stats(.landmark).unlockLevel && !g.landmarkBuilt {
                            row("\(info.building(.landmark).name) unlocked", "Build it in the Town Hall, under Build to win.")
                        }
                        row("Land: \(g.buildings.count) of \(g.landLimit) used", "More land costs \(info.describe(g.nextLandCost)), in the Town Hall under Build.")
                    } header: {
                        Text("People").accessibilityAddTraits(.isHeader)
                    }

                    if let p = g.activePlea, let c = g.citizen(p.citizenID) {
                        Section {
                            Button("\(c.name) needs you right now!") { store.showPlea = true }
                        } header: {
                            Text("Urgent").accessibilityAddTraits(.isHeader)
                        }
                    }

                    if let v = g.vote {
                        Section {
                            let t = g.tally(v)
                            row("Vote on \(Laws.name(v.law))", "Ends in \(g.days(max(1, v.endsDay - g.day))). \(t.yes) yes, \(t.no) no so far. Ask people for their votes at the \(info.building(.townHall).name).")
                        } header: {
                            Text("Town hall").accessibilityAddTraits(.isHeader)
                        }
                    }

                    if let r = g.request {
                        Section {
                            row(g.describe(r), g.requestMet(r) ? "Done! The reward comes when the day ends." : "Not done yet.")
                        } header: {
                            Text("Request").accessibilityAddTraits(.isHeader)
                        }
                    }

                    if !g.people.isEmpty {
                        Section {
                            let unvisited = g.people.filter { g.canTalk($0) }.count
                            Button {
                                store.selectedTab = .people
                            } label: {
                                Text(partnerLine(g) + "\(unvisited) of \(g.people.count) \(info.people) haven't talked with you today.")
                            }
                            NavigationLink {
                                PartyView()
                            } label: {
                                Text(g.party != nil ? "Party going on! Go back to it." : g.partyReadyIn > 0 ? "Host a party, ready in \(g.days(g.partyReadyIn))" : "Host a party")
                            }
                        } header: {
                            Text("People").accessibilityAddTraits(.isHeader)
                        }
                    }

                    if g.rivalAbout != nil || g.neighbor != nil {
                        aroundTownSection(g)
                    }

                    if let report = g.reports.first {
                        Section {
                            ForEach(Array(report.lines.enumerated()), id: \.offset) { _, line in
                                Text(line)
                            }
                            NavigationLink("Earlier days") { HistoryView() }
                        NavigationLink("Read \(g.paperName)") { PaperView() }
                        } header: {
                            Text("News").accessibilityAddTraits(.isHeader)
                        }
                    }

                    Section {
                        NavigationLink("Achievements, \(g.unlocked.count) of \(AchievementID.allCases.count)") { AchievementsView() }
                        NavigationLink("Settings") { SettingsView() }
                        NavigationLink("How to play") { HelpView() }
                        NavigationLink("Credits") { CreditsView() }
                    } header: {
                        Text("More").accessibilityAddTraits(.isHeader)
                    }
                }
                .textCase(nil)
                .navigationTitle(g.townName)
                .navigationBarTitleDisplayMode(.inline)
                .accessibilityAction(.magicTap) { store.endDay() }
            }
        }
    }

    /// Weather, emergencies, holidays and the daily challenge.
    @ViewBuilder
    private func todaySection(_ g: GameState) -> some View {
        Section {
            if let d = g.activeDisaster {
                Button("Emergency at \(g.disasterBuilding(d).map { g.name(of: $0) } ?? "a building")! Decide what to do.") { store.showDisaster = true }
                    .font(.headline)
            }
            if let f = g.forecast { Text(f) }
            if let h = g.holidayToday {
                ForEach(g.holidayActions(h), id: \.self) { a in
                    Button(g.holidayDone(a) ? "\(g.holidayLabel(a)). Done this year." : g.holidayLabel(a)) {
                        store.run("sfx-levelup") { $0.celebrate(a) }
                    }
                    .disabled(g.holidayDone(a))
                }
            }
            NavigationLink {
                PhoneView()
            } label: {
                Text(g.unreadTexts > 0 ? "Phone, \(g.unreadTexts) new \(g.unreadTexts == 1 ? "text" : "texts")" : (g.textsToAnswer > 0 ? "Phone, \(g.textsToAnswer) to answer" : "Phone"))
            }
            if let f = g.courtFile {
                Text("Court case waiting: \(f.title). Hear it in the Town Hall, under Court.")
            }
            if let q = g.activeQuest, let step = g.questStep {
                Text("Town story: \(q.title). \(g.fillQuest(step.text))")
                ForEach(Array(step.choices.enumerated()), id: \.offset) { i, choice in
                    Button(g.fillQuest(choice.label)) { store.run { $0.chooseQuest(i) } }
                }
            }
            if let c = g.challenge, c.day == g.day {
                row("Daily challenge: \(g.challengeText(c))",
                    g.challengeStatus(c) + " Reward: \(g.info.describe(g.challengeReward)).\((g.challengeStreak ?? 0) > 0 ? " Streak: \(g.challengeStreak ?? 0)." : "")")
            }
        } header: {
            Text(g.holidayToday.map { "Today: \($0.name)!" } ?? "Today").accessibilityAddTraits(.isHeader)
        }
    }

    /// Your rival and the town next door. (Your pet lives on the Home tab.)
    @ViewBuilder
    private func aroundTownSection(_ g: GameState) -> some View {
        Section {
            if let about = g.rivalAbout {
                Text(about)
                Button("Hold a big sale, \(Rivals.saleCost) \(g.info.coins)") { store.run("sfx-coin") { $0.holdSale() } }
                    .accessibilityHint(g.saleCheck() ?? "Each sale weakens their shop. Three and they give up.")
                Button("Buy them out, \(Rivals.buyOutCost(g.townLevel)) \(g.info.coins)") { store.run("sfx-coin") { $0.buyOutRival() } }
                    .accessibilityHint(g.buyOutCheck() ?? "Ends it right away, but they won't like you for it.")
                Button("Make peace") { store.run { $0.makePeace() } }
                    .accessibilityHint(g.peaceCheck() ?? "They'll close their shop and might join yours.")
            }
            if let n = g.neighbor {
                NavigationLink {
                    NeighborView()
                } label: {
                    Text("Your neighbor: \(n.name), \(g.relationWord(n)).\(g.contestReadyIn == 0 ? " A contest is ready." : "")")
                }
            }
        } header: {
            Text("Around town").accessibilityAddTraits(.isHeader)
        }
    }

    private func row(_ title: String, _ detail: String?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.body)
            if let detail { Text(detail).font(.subheadline).foregroundStyle(.secondary) }
        }
        .accessibilityElement(children: .combine)
    }

    private func foodLine(_ g: GameState, _ e: Economy) -> String {
        var s = "Make \(e.made.food), eat \(e.foodEaten). " + store.trend(e.net.food) + "."
        if e.net.food < 0 && g.stock.food > 0 {
            s += " Runs out in \(g.days(max(1, g.stock.food / -e.net.food)))."
        } else if e.net.food < 0 {
            s += " Your \(g.info.people) are going hungry!"
        }
        return s
    }

    private func happinessLine(_ g: GameState, _ e: Economy) -> String {
        let direction = e.happinessTarget > Int(g.happiness) + 1 ? "Going up" : e.happinessTarget < Int(g.happiness) - 1 ? "Going down" : "Steady"
        let reasons = e.happinessReasons.map { "\($0.0) \($0.1 > 0 ? "+" : "")\($0.1)" }.joined(separator: ", ")
        return "\(direction), toward \(e.happinessTarget). \(reasons)."
    }

    private func capitalized(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

    private func partnerLine(_ g: GameState) -> String {
        guard let p = g.partner else { return "" }
        return "Your partner is \(p.name). "
    }
}

struct HistoryView: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        List {
            ForEach(store.game?.reports ?? [], id: \.day) { report in
                Section {
                    ForEach(Array(report.lines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                    }
                } header: {
                    Text(report.summary).accessibilityAddTraits(.isHeader)
                }
            }
        }
        .navigationTitle("Earlier days")
    }
}
