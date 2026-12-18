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
        case .farm: return "The \(townName) Gazette"
        case .space: return "The \(townName) Star Report"
        case .city: return "The \(townName) Times"
        case .ocean: return "The \(townName) Tide"
        case .haunted: return "The \(townName) Howler"
        }
    }

    var radioStation: (station: String, dj: String) {
        switch theme {
        case .farm: return ("Radio Barnyard", "Dusty")
        case .space: return ("Orbit FM", "Cosmo")
        case .city: return ("City Beats 101", "Max")
        case .ocean: return ("Deep Sea Radio", "Shelly")
        case .haunted: return ("Radio Spooky 13", "Count Vinyl")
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
            ["Emergency", "won", "is now a", "baby", "Election", "grown up", "rival", "neighbor", "It's "].contains { l.contains($0) }
        } ?? latest?.lines.first ?? "A brand new day in \(townName)."
        sections.append(PaperSection(title: "Headline", lines: [headline]))

        var weatherLines: [String] = []
        if let f = forecast { weatherLines.append(f) }
        weatherLines.append("Season: \(season.name).")
        sections.append(PaperSection(title: "Weather", lines: weatherLines))

        let e = economy()
        sections.append(PaperSection(title: "Town numbers", lines: [
            "\(population) \(info.people), \(happinessWord(happiness)).",
            "\(stock.coins) \(info.coins), \(stock.food) \(info.food), \(stock.materials) \(info.materials).",
            "\(e.unemployed) without a job. \(buildings.count) buildings.",
            "Mayor approval: \(approval) percent.",
        ]))

        var gossip: [String] = []
        if let r = lastRuling { gossip.append(r) }
        if let p = partner { gossip.append("Spotted: the mayor and \(p.name), still the cutest couple in town.") }
        else if let d = people.first(where: { $0.romance == .dating }) { gossip.append("Rumor has it the mayor and \(d.name) are an item!") }
        if let countdown = babyCountdown() { gossip.append("Word is, the mayor's family is growing. \(countdown)") }
        for k in kids.prefix(2) { gossip.append("\(k.name), the mayor's \(stage(k).word), was seen \(["giggling at the market", "climbing a tree they shouldn't", "reading in the library", "telling jokes to a bus driver"][(day + k.id) % 4]).") }
        if let r = rivalCitizen { gossip.append("\(r.name) is still telling everyone they'd make a better mayor. Would they?") }
        if let upset = people.first(where: { mood($0) == .upset }) { gossip.append("\(upset.name) was seen sulking. Someone's in trouble.") }
        if let happy = people.first(where: { mood($0) == .great && $0.romance == .none }) { gossip.append("\(happy.name) can't stop smiling today. What's their secret?") }
        if let p = pet { gossip.append("\(p.name) the \(petKind(p)) was voted cutest resident again.") }
        if gossip.isEmpty { gossip.append("Quiet times. Even the gossips are taking a day off.") }
        sections.append(PaperSection(title: "Gossip", lines: Array(gossip.prefix(4))))

        var today: [String] = []
        if let h = holidayToday { today.append("Today is \(h.name)! Celebrate on the Town tab.") }
        if let c = challenge, c.day == day { today.append("Daily challenge: \(challengeText(c))") }
        if let d = activeDisaster { today.append("Emergency at \(disasterBuilding(d).map { name(of: $0) } ?? "a building")! The mayor must decide what to do.") }
        if let v = vote { today.append("Vote on \(Laws.name(v.law)) ends in \(days(max(1, v.endsDay - day))).") }
        if !today.isEmpty { sections.append(PaperSection(title: "Today", lines: today)) }

        if let n = neighbor {
            sections.append(PaperSection(title: "Next door", lines: [describe(n)]))
        }

        let ads = ["For sale: a slightly used \(info.vehicle(.transport).name). Only got lost twice.",
                   "Wanted: someone to tell the \(info.building(.materialMaker).name) to be quieter. Signed, everyone.",
                   "Lost: one left sock. If found, please return to the mayor's office.",
                   "Free hugs at the \(info.building(.park).name), noon till one.",
                   "Learn to cook \(info.food) twelve different ways! Ask at the \(info.building(.restaurant).name).",
                   "Room for rent. View of the \(info.building(.landmark).name), if you squint."]
        sections.append(PaperSection(title: "Classifieds", lines: [ads[day % ads.count], ads[(day + 2) % ads.count]]))
        return sections
    }

    func radioIntro() -> String {
        let r = radioStation
        let hello = ["Good morning, \(townName)!", "Rise and shine, \(townName)!", "Hello, hello, \(townName)!"][day % 3]
        return "\(hello) This is \(r.dj) on \(r.station), and here's your news."
    }

    func radioOutro() -> String {
        let r = radioStation
        var s = ""
        if let w = weather { s += "Out the window: \(Weathers.name(w, theme).lowercased()). " }
        let sign = ["Stay happy out there!", "Be good to each other!", "Don't touch that dial!"][day % 3]
        return s + "That's the news. \(r.dj) on \(r.station). \(sign)"
    }
}
