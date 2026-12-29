import Foundation

/// Laws you write at the town hall. Residents vote on them.
enum LawID: String, Codable, CaseIterable, Identifiable {
    case highTaxes, freeHealth, weekendFestivals, petFriendly, nightShifts, quietHours, buildAnywhere, curfew
    var id: String { rawValue }
}

/// A law being voted on.
struct Vote: Codable, Equatable {
    var law: LawID
    var endsDay: Int
    /// Residents you talked into voting yes.
    var swayed: [Int] = []
    /// Residents you already asked.
    var asked: [Int] = []
    var lawyer = false
}

enum Laws {
    static let voteDays = 2
    static let electionEvery = 30

    static func name(_ l: LawID) -> String {
        switch l {
        case .highTaxes: return tr("Higher taxes")
        case .freeHealth: return tr("Free healthcare")
        case .weekendFestivals: return tr("Weekend festivals")
        case .petFriendly: return tr("Pet-friendly town")
        case .nightShifts: return tr("Night shifts allowed")
        case .quietHours: return tr("Quiet hours")
        case .buildAnywhere: return tr("Build anywhere")
        case .curfew: return tr("Curfew")
        }
    }

    static func about(_ l: LawID, _ info: ThemeInfo) -> String {
        switch l {
        case .highTaxes: return tr("Taxes bring in half again as many \(info.coins), but people are less happy.")
        case .freeHealth: return tr("Costs \(info.coins) every day, one for every 5 \(info.people), but everyone is happier and safer.")
        case .weekendFestivals: return tr("Much happier town, but workplaces make 10 percent less.")
        case .petFriendly: return tr("Pets everywhere! A bit happier, and a little upkeep for pet parks.")
        case .nightShifts: return tr("Adding shifts costs half as much. People grumble a little.")
        case .quietHours: return tr("Peace and quiet. A bit happier, but \(info.materials) workshops make 10 percent less.")
        case .buildAnywhere: return tr("Land costs 30 percent less. People complain about the mess.")
        case .curfew: return tr("Far fewer bad surprises, but people hate being told to go home.")
        }
    }

    /// What each personality thinks of a law, from -2 (hates it) to 2 (loves it).
    static func leaning(_ p: Personality, _ l: LawID) -> Double {
        switch (l, p) {
        case (.highTaxes, .ambitious), (.highTaxes, .grumpy): return -2
        case (.highTaxes, .dreamy): return 0
        case (.highTaxes, _): return -1
        case (.freeHealth, .ambitious): return -1
        case (.freeHealth, .shy), (.freeHealth, .cheerful): return 2
        case (.freeHealth, _): return 1
        case (.weekendFestivals, .cheerful), (.weekendFestivals, .dreamy): return 2
        case (.weekendFestivals, .grumpy), (.weekendFestivals, .ambitious): return -1
        case (.weekendFestivals, .shy): return 0
        case (.petFriendly, .grumpy): return -1
        case (.petFriendly, .ambitious): return 0
        case (.petFriendly, _): return 2
        case (.nightShifts, .ambitious): return 2
        case (.nightShifts, .dreamy), (.nightShifts, .shy): return -1
        case (.nightShifts, _): return 0
        case (.quietHours, .shy), (.quietHours, .grumpy): return 2
        case (.quietHours, .cheerful): return -2
        case (.quietHours, _): return 0
        case (.buildAnywhere, .ambitious): return 2
        case (.buildAnywhere, .dreamy): return -2
        case (.buildAnywhere, _): return -1
        case (.curfew, .grumpy): return 1
        case (.curfew, .shy): return 0
        case (.curfew, _): return -2
        }
    }

    static func lawyerCost(_ townLevel: Int) -> Int { 100 + 25 * townLevel }
}

extension GameState {
    var lawsInForce: [LawID] { laws ?? [] }
    func law(_ l: LawID) -> Bool { lawsInForce.contains(l) }

    var hasTownHall: Bool { finishedCount(.townHall) > 0 }

    // MARK: - Who votes how

    /// Above zero means yes.
    func support(_ c: Citizen, for l: LawID, vote: Vote? = nil) -> Double {
        if c.romance != .none && !holdsGrudge(c) { return 5 }   // Love votes with you.
        var s = Laws.leaning(c.personality, l)
        s += Double(c.friendship - 50) / 40     // People who like you trust you.
        if holdsGrudge(c) || mood(c) == .upset { s -= 2 }
        if let v = vote, v.swayed.contains(c.id) { s += 3 }
        if let v = vote, v.lawyer { s += 0.75 }
        return s
    }

    func tally(_ v: Vote) -> (yes: Int, no: Int) {
        let yes = people.filter { support($0, for: v.law, vote: v) > 0 }.count
        return (yes, people.count - yes)
    }

    // MARK: - Writing a law

    func proposeCheck(_ l: LawID) -> String? {
        if vote != nil { return tr("A vote is already going on.") }
        if law(l) { return tr("That's already the law.") }
        if people.isEmpty { return tr("Nobody here to vote yet.") }
        return nil
    }

    mutating func propose(_ l: LawID) -> ActionResult {
        if let problem = proposeCheck(l) { return ActionResult(ok: false, message: problem) }
        let v = Vote(law: l, endsDay: day + Laws.voteDays)
        vote = v
        let t = tally(v)
        return ActionResult(ok: true, message: tr("You put \(Laws.name(l)) to a vote. It ends in \(days(Laws.voteDays)). Right now \(t.yes) would vote yes and \(t.no) no. Talk people into it before then!"))
    }

    /// Ask a resident for their vote. Once each per vote.
    mutating func lobby(_ id: Int) -> ActionResult {
        guard var v = vote, let c = citizen(id) else { return ActionResult(ok: false, message: tr("There's no vote right now.")) }
        if v.asked.contains(id) { return ActionResult(ok: false, message: tr("You already asked \(c.name).")) }
        v.asked.append(id)
        let before = support(c, for: v.law, vote: v)
        if before > 0 {
            vote = v
            return ActionResult(ok: true, message: tr("\(c.name): Don't worry, mayor, you've got my vote."))
        }
        let chance = min(0.9, max(0.1, 0.35 + Double(c.friendship - 40) / 100 + before / 10 + (hasTownHall ? 0.15 : 0)))
        if roll() < chance {
            v.swayed.append(id)
            vote = v
            return ActionResult(ok: true, message: tr("\(c.name) thinks it over. Fine. You've convinced me. I'll vote yes."))
        }
        vote = v
        let no: String
        switch c.personality {
        case .grumpy: no = tr("Absolutely not. Over my dead body.")
        case .shy: no = tr("Um... I'm sorry, I just can't vote for that.")
        case .cheerful: no = tr("Aw, I like you, but not this one!")
        case .dreamy: no = tr("It just doesn't feel right to me.")
        case .ambitious: no = tr("Bad for business. My answer is no.")
        }
        return ActionResult(ok: false, message: "\(c.name): \(no)")
    }

    mutating func hireLawyer() -> ActionResult {
        guard var v = vote else { return ActionResult(ok: false, message: tr("There's no vote right now.")) }
        if v.lawyer { return ActionResult(ok: false, message: tr("Your lawyer is already on it.")) }
        let cost = Laws.lawyerCost(townLevel)
        guard stock.coins >= cost else { return ActionResult(ok: false, message: tr("A good lawyer costs \(cost) \(info.coins).")) }
        stock.coins -= cost
        v.lawyer = true
        vote = v
        let t = tally(v)
        return ActionResult(ok: true, message: tr("Your lawyer gets to work, handing out flyers and giving speeches. Now \(t.yes) would vote yes and \(t.no) no."))
    }

    mutating func cancelVote() -> ActionResult {
        guard let v = vote else { return ActionResult(ok: false, message: tr("There's no vote right now.")) }
        vote = nil
        return ActionResult(ok: true, message: tr("You pulled \(Laws.name(v.law)) from the vote."))
    }

    mutating func repeal(_ l: LawID) -> ActionResult {
        guard law(l) else { return ActionResult(ok: false, message: tr("That's not a law.")) }
        laws = lawsInForce.filter { $0 != l }
        return ActionResult(ok: true, message: tr("\(Laws.name(l)) is no longer the law."))
    }

    // MARK: - Each night

    mutating func lawDay(into report: inout DayReport) {
        let tomorrow = day + 1
        if let v = vote, v.endsDay <= tomorrow {
            vote = nil
            let t = tally(v)
            if t.yes > t.no {
                laws = lawsInForce + [v.law]
                report.lines.append(tr("The vote is in! \(Laws.name(v.law)) passed, \(t.yes) to \(t.no). It's now the law."))
                report.goodNews = true
                // Those who hated it take to the streets.
                let angry = people.filter { support($0, for: v.law, vote: v) < 0 && Laws.leaning($0.personality, v.law) <= -2 }
                if !angry.isEmpty {
                    for c in angry {
                        change(c.id) { $0.mood = .down; $0.moodReason = tr("I can't believe that law passed.") }
                    }
                    modifiers.append(Modifier(text: tr("Protest against \(Laws.name(v.law))"), happiness: -3, daysLeft: 2))
                    let names = angry.prefix(3).map(\.name).joined(separator: ", ")
                    report.lines.append(tr("\(names)\(angry.count > 3 ? tr(" and others") : "") are protesting outside the \(info.building(.townHall).name) with signs."))
                }
            } else {
                report.lines.append(tr("The vote is in. \(Laws.name(v.law)) failed, \(t.yes) to \(t.no). Maybe try again after making some friends."))
                report.badNews = true
            }
        }
        electionDay(into: &report)
    }

    // MARK: - Elections

    var nextElection: Int { (lastElection ?? 0) + Laws.electionEvery }

    func votesForYou(_ c: Citizen) -> Bool {
        if c.romance != .none && !holdsGrudge(c) { return true }
        var score = Double(c.friendship) * 0.4 + happiness * 0.6
        if holdsGrudge(c) || mood(c) == .upset { score -= 25 }
        if c.personality == .grumpy { score -= 5 }
        // A rival's campaign sways people who don't know you well.
        if rivalCitizen != nil && c.friendship < 50 { score -= 8 }
        if c.id == challengerID { return false }
        return score >= 38
    }

    func rival() -> Citizen? {
        if let id = challengerID, let c = citizen(id) { return c }
        if let r = rivalCitizen { return r }
        return people.filter { $0.romance == .none && $0.yourKid != true }.min { a, b in
            (a.personality == .ambitious ? 0 : 1, a.friendship) < (b.personality == .ambitious ? 0 : 1, b.friendship)
        }
    }

    mutating func electionDay(into report: inout DayReport) {
        guard electionsOn != false, !people.isEmpty else { return }
        let tomorrow = day + 1
        if lastElection == nil { lastElection = max(0, day - 5) }
        if nextElection - tomorrow == 5 {
            // Who runs: your rival, sometimes your own grown-up kid, or someone ambitious.
            let kid = grownKids.first { $0.personality == .ambitious } ?? grownKids.randomElementSeeded(&self)
            if let r = rivalCitizen {
                challengerID = r.id
            } else if let k = kid, roll() < 0.4 {
                challengerID = k.id
                report.lines.append(tr("Election in 5 days! Your own kid, \(k.name), is running against you! They say it's nothing personal. It's a little personal."))
                return
            } else {
                challengerID = rival()?.id
            }
            report.lines.append(tr("Election in 5 days! \(rival()?.name ?? tr("Someone")) is running against you. Keep people happy and make friends."))
        }
        guard tomorrow >= nextElection else { return }
        lastElection = tomorrow
        let yes = people.filter { votesForYou($0) }.count
        let no = people.count - yes
        let challenger = rival()?.name ?? tr("your rival")
        let familyRace = rival()?.yourKid == true
        defer { challengerID = nil }
        if yes > no {
            modifiers.append(Modifier(text: tr("Mayor re-elected"), happiness: 5, daysLeft: 3))
            let prize = Resources(coins: 50 + 25 * townLevel)
            stock = stock + prize
            grant(.reElected)
            report.lines.append(tr("Election day! You beat \(challenger), \(yes) votes to \(no). The town throws you a victory parade and donates \(info.describe(prize))."))
            if familyRace { report.lines.append(tr("\(challenger) gives you a hug: \"Next time, I'm winning.\" You're very proud.")) }
            if let r = rivalCitizen, r.name == challenger { rivalStrength = max(1, (rivalStrength ?? Rivals.strength) - 1) }
            report.goodNews = true
        } else {
            grant(.comeback)
            let fine = stock.coins / 4
            stock.coins -= fine
            var line = tr("Election day. You lost to \(challenger), \(yes) to \(no)! After a recount, the town gives you one more chance, but it costs \(fine) \(info.coins).")
            if let newest = lawsInForce.last {
                laws = Array(lawsInForce.dropLast())
                line += tr(" \(challenger)'s supporters got \(Laws.name(newest)) thrown out.")
            }
            report.lines.append(line + tr(" Make friends before the next election."))
            report.badNews = true
        }
    }
}
