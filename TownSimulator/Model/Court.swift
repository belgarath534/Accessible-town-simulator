import Foundation

/// A case two residents bring to the mayor.
struct CourtCase: Codable, Equatable {
    var id: String
    var plaintiff: Int
    var defendant: Int
    var day: Int
}

enum Ruling: String, CaseIterable {
    case plaintiff, defendant, compromise, dismiss
}

struct CaseFile {
    var id: String
    var title: String
    /// {a} is the one bringing the case, {b} the one they're upset with.
    var claim: String
    var defense: String
    var compromise: String
}

enum Court {
    static let firstDay = 6
    static let gapDays = 5
    static let waitDays = 3

    static let cases: [CaseFile] = [
        CaseFile(id: "goat", title: "The Laundry Goat", claim: "{a} says {b}'s goat ate their laundry off the line. All of it. Even the fancy socks.", defense: "{b} says the goat was provoked. Those socks were very loud.", compromise: "{b} buys new socks, and {a} builds a goat-proof fence."),
        CaseFile(id: "drums", title: "Midnight Drums", claim: "{a} says {b} practices the drums at midnight, every night.", defense: "{b} says midnight is the only time the drums feel right.", compromise: "Drums are allowed until nine o'clock. Not one minute later."),
        CaseFile(id: "apples", title: "The Apple Tree", claim: "{a} says {b}'s apple tree drops apples all over their yard.", defense: "{b} says {a} eats every single one of those apples.", compromise: "They share the apples. Pie for both houses."),
        CaseFile(id: "pie", title: "The Stolen Recipe", claim: "{a} says {b} copied their prize-winning pie recipe.", defense: "{b} says everybody puts cinnamon in pie. That's not stealing, that's pie.", compromise: "A bake-off rematch, and the whole town gets to judge."),
        CaseFile(id: "parking", title: "The Parking Spot", claim: "{a} says {b} parks right in front of their door every single day.", defense: "{b} says there's nowhere else to park.", compromise: "They take turns: odd days and even days."),
        CaseFile(id: "ladder", title: "The Borrowed Ladder", claim: "{a} lent {b} a ladder two years ago and never got it back.", defense: "{b} insists the ladder was a gift.", compromise: "{b} returns the ladder with a thank-you card."),
        CaseFile(id: "singing", title: "The Five O'Clock Song", claim: "{a} says {b}'s pet sings every morning at five.", defense: "{b} says their pet is simply very talented.", compromise: "The pet gets singing lessons, and practices after lunch."),
        CaseFile(id: "bet", title: "The Unpaid Bet", claim: "{a} says {b} lost a bet about the weather and won't pay up.", defense: "{b} says it was obviously a joke bet.", compromise: "Half now, and {b} buys lunch."),
        CaseFile(id: "gnome", title: "The Wandering Gnome", claim: "{a} says {b} moves their garden gnome every night as a prank.", defense: "{b} says, with a straight face, that the gnome moves by itself.", compromise: "The gnome gets its own little house, right between their yards."),
        CaseFile(id: "nickname", title: "The Embarrassing Nickname", claim: "{a} says {b} told the whole town their childhood nickname.", defense: "{b} says it's a cute nickname and everyone loves it.", compromise: "{b} says sorry in the newspaper, and the nickname is retired."),
    ]

    static func file(_ id: String) -> CaseFile? { cases.first { $0.id == id } }
}

extension GameState {
    var courtFile: CaseFile? { courtCase.flatMap { Court.file($0.id) } }

    func fillCase(_ s: String) -> String {
        guard let c = courtCase else { return s }
        return s.replacingOccurrences(of: "{a}", with: citizen(c.plaintiff)?.name ?? "someone")
            .replacingOccurrences(of: "{b}", with: citizen(c.defendant)?.name ?? "someone")
    }

    func rulingLabel(_ r: Ruling) -> String {
        guard let c = courtCase else { return "" }
        let a = citizen(c.plaintiff)?.name ?? "them", b = citizen(c.defendant)?.name ?? "them"
        switch r {
        case .plaintiff: return "Rule for \(a)"
        case .defendant: return "Rule for \(b)"
        case .compromise: return "Find a middle ground: " + fillCase(courtFile?.compromise ?? "")
        case .dismiss: return "Throw the case out"
        }
    }

    func rulingHint(_ r: Ruling) -> String {
        switch r {
        case .plaintiff, .defendant: return "The winner will love you. The other one won't."
        case .compromise: return "Nobody gets everything, but both feel heard."
        case .dismiss: return "Neither of them will be happy."
        }
    }

    mutating func judge(_ r: Ruling) -> ActionResult {
        guard let c = courtCase, let f = courtFile, let a = citizen(c.plaintiff), let b = citizen(c.defendant) else {
            courtCase = nil
            return ActionResult(ok: false, message: "There's no case today.")
        }
        func hurt(_ who: Citizen) -> Int { who.personality == .grumpy ? -9 : -6 }
        let line: String
        switch r {
        case .plaintiff:
            change(a.id) { $0.friendship = min(100, $0.friendship + 7) }
            change(b.id) { $0.friendship = max(0, $0.friendship + hurt(b)) }
            line = "You rule for \(a.name). \(a.name) cheers. \(b.name) storms out of the room."
            lastRuling = "Court news: in the case of \(f.title), the mayor ruled for \(a.name). \(b.name) says they'll remember this."
        case .defendant:
            change(b.id) { $0.friendship = min(100, $0.friendship + 7) }
            change(a.id) { $0.friendship = max(0, $0.friendship + hurt(a)) }
            line = "You rule for \(b.name). \(b.name) breathes a big sigh of relief. \(a.name) can't believe it."
            lastRuling = "Court news: in the case of \(f.title), the mayor sided with \(b.name). \(a.name) is still fuming."
        case .compromise:
            change(a.id) { $0.friendship = min(100, $0.friendship + 3) }
            change(b.id) { $0.friendship = min(100, $0.friendship + 3) }
            modifiers.append(Modifier(text: "A fair mayor", happiness: 2, daysLeft: 3))
            line = "You find a middle ground. \(fillCase(f.compromise)) \(a.name) and \(b.name) shake hands. Reluctantly, but they do."
            lastRuling = "Court news: in the case of \(f.title), the mayor found a fair middle ground. \(fillCase(f.compromise))"
        case .dismiss:
            change(a.id) { $0.friendship = max(0, $0.friendship - 3) }
            change(b.id) { $0.friendship = max(0, $0.friendship - 2) }
            line = "You throw the case out. \"Work it out yourselves.\" Neither of them looks happy."
            lastRuling = "Court news: the mayor threw out the case of \(f.title). Nobody knows who was right."
        }
        courtCase = nil
        casesJudged = (casesJudged ?? 0) + 1
        nextCourtDay = day + Court.gapDays
        if (casesJudged ?? 0) >= 5 { grant(.judge) }
        return ActionResult(ok: true, message: line)
    }

    /// A new case now and then; a case left waiting too long goes badly.
    mutating func courtDay(into report: inout DayReport) {
        let tomorrow = day + 1
        if let c = courtCase, tomorrow - c.day >= Court.waitDays {
            for id in [c.plaintiff, c.defendant] where citizen(id) != nil {
                change(id) { $0.friendship = max(0, $0.friendship - 3) }
            }
            report.lines.append("You never showed up to court for \(courtFile?.title ?? "the case"). Both sides are annoyed.")
            lastRuling = "Court news: the mayor skipped court. The case of \(courtFile?.title ?? "the case") is still unsolved."
            courtCase = nil
            nextCourtDay = tomorrow + Court.gapDays
            return
        }
        guard courtCase == nil, tomorrow >= max(Court.firstDay, nextCourtDay ?? 0), roll() < 0.3 else { return }
        let pool = people.filter { $0.romance != .partner && $0.yourKid != true }
        guard pool.count >= 2, let a = pool.randomElementSeeded(&self),
              let b = pool.filter({ $0.id != a.id }).randomElementSeeded(&self) else { return }
        let f = Court.cases[Int(roll() * Double(Court.cases.count)) % Court.cases.count]
        courtCase = CourtCase(id: f.id, plaintiff: a.id, defendant: b.id, day: tomorrow)
        report.lines.append("Court day! \(a.name) is bringing \(b.name) to court over \(f.title.lowercased()). Hear the case in the Town Hall, under Court, within \(days(Court.waitDays)).")
    }
}
