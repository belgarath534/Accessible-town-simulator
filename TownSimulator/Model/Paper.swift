import Foundation

// MARK: - The daily paper and the town radio

struct PaperSection: Identifiable {
    var title: String
    var lines: [String]
    var id: String { title }
}

extension GameState {
    var paperName: String {
        switch theme {
        case .farm: return tr("The \(townName) Gazette")
        case .space: return tr("The \(townName) Star Report")
        case .city: return tr("The \(townName) Times")
        case .ocean: return tr("The \(townName) Tide")
        case .haunted: return tr("The \(townName) Howler")
        }
    }

    var radioStation: (station: String, dj: String) {
        switch theme {
        case .farm: return (tr("Radio Barnyard"), tr("Dusty"))
        case .space: return (tr("Orbit FM"), tr("Cosmo"))
        case .city: return (tr("City Beats 101"), tr("Max"))
        case .ocean: return (tr("Deep Sea Radio"), tr("Shelly"))
        case .haunted: return (tr("Radio Spooky 13"), tr("Count Vinyl"))
        }
    }

    /// Percent of the people you know who would vote for you today.
    var approval: Int {
        guard !people.isEmpty else { return Int(happiness) }
        return people.filter { votesForYou($0) }.count * 100 / people.count
    }

    func newspaper() -> [PaperSection] {
        var sections: [PaperSection] = []
        let latest = reports.first
        let headline = latest?.lines.first { l in
            [tr("Emergency"), tr("won"), tr("is now a"), tr("baby"), tr("Election"), tr("grown up"), tr("rival"), tr("neighbor"), tr("It's ")].contains { l.contains($0) }
        } ?? latest?.lines.first ?? tr("A brand new day in \(townName).")
        sections.append(PaperSection(title: tr("Headline"), lines: [headline]))

        var weatherLines: [String] = []
        if let f = forecast { weatherLines.append(f) }
        weatherLines.append(tr("Season: \(season.name)."))
        sections.append(PaperSection(title: tr("Weather"), lines: weatherLines))

        let e = economy()
        sections.append(PaperSection(title: tr("Town numbers"), lines: [
            "\(population) \(info.people), \(happinessWord(happiness)).",
            "\(stock.coins) \(info.coins), \(stock.food) \(info.food), \(stock.materials) \(info.materials).",
            tr("\(e.unemployed) without a job. \(buildings.count) buildings."),
            tr("Mayor approval: \(approval) percent."),
        ]))

        var gossip: [String] = []
        if let r = lastRuling { gossip.append(r) }
        if let p = partner { gossip.append(tr("Spotted: the mayor and \(p.name), still the cutest couple in town.")) }
        else if let d = people.first(where: { $0.romance == .dating }) { gossip.append(tr("Rumor has it the mayor and \(d.name) are an item!")) }
        if let countdown = babyCountdown() { gossip.append(tr("Word is, the mayor's family is growing. \(countdown)")) }
        for k in kids.prefix(2) { gossip.append(tr("\(k.name), the mayor's \(stage(k).word), was seen \([tr("giggling at the market"), tr("climbing a tree they shouldn't"), tr("reading in the library"), tr("telling jokes to a bus driver")][(day + k.id) % 4]).")) }
        if let r = rivalCitizen { gossip.append(tr("\(r.name) is still telling everyone they'd make a better mayor. Would they?")) }
        if let upset = people.first(where: { mood($0) == .upset }) { gossip.append(tr("\(upset.name) was seen sulking. Someone's in trouble.")) }
        if let happy = people.first(where: { mood($0) == .great && $0.romance == .none }) { gossip.append(tr("\(happy.name) can't stop smiling today. What's their secret?")) }
        if let p = pet { gossip.append(tr("\(p.name) the \(petKind(p)) was voted cutest resident again.")) }
        if gossip.isEmpty { gossip.append(tr("Quiet times. Even the gossips are taking a day off.")) }
        sections.append(PaperSection(title: tr("Gossip"), lines: Array(gossip.prefix(4))))

        var today: [String] = []
        if let h = holidayToday { today.append(tr("Today is \(h.name)! Celebrate on the Town tab.")) }
        if let c = challenge, c.day == day { today.append(tr("Daily challenge: \(challengeText(c))")) }
        if let d = activeDisaster { today.append(tr("Emergency at \(disasterBuilding(d).map { name(of: $0) } ?? tr("a building"))! The mayor must decide what to do.")) }
        if let v = vote { today.append(tr("Vote on \(Laws.name(v.law)) ends in \(days(max(1, v.endsDay - day))).")) }
        if !today.isEmpty { sections.append(PaperSection(title: tr("Today"), lines: today)) }

        if let n = neighbor {
            sections.append(PaperSection(title: tr("Next door"), lines: [describe(n)]))
        }

        let ads = [tr("For sale: a slightly used \(info.vehicle(.transport).name). Only got lost twice."),
                   tr("Wanted: someone to tell the \(info.building(.materialMaker).name) to be quieter. Signed, everyone."),
                   tr("Lost: one left sock. If found, please return to the mayor's office."),
                   tr("Free hugs at the \(info.building(.park).name), noon till one."),
                   tr("Learn to cook \(info.food) twelve different ways! Ask at the \(info.building(.restaurant).name)."),
                   tr("Room for rent. View of the \(info.building(.landmark).name), if you squint.")]
        sections.append(PaperSection(title: tr("Classifieds"), lines: [ads[day % ads.count], ads[(day + 2) % ads.count]]))
        return sections
    }

    func radioIntro() -> String {
        let r = radioStation
        let hello = [tr("Good morning, \(townName)!"), tr("Rise and shine, \(townName)!"), tr("Hello, hello, \(townName)!")][day % 3]
        return tr("\(hello) This is \(r.dj) on \(r.station), and here's your news.")
    }

    func radioOutro() -> String {
        let r = radioStation
        var s = ""
        if let w = weather { s += tr("Out the window: \(Weathers.name(w, theme).lowercased()). ") }
        let sign = [tr("Stay happy out there!"), tr("Be good to each other!"), tr("Don't touch that dial!")][day % 3]
        return s + tr("That's the news. \(r.dj) on \(r.station). \(sign)")
    }
}
