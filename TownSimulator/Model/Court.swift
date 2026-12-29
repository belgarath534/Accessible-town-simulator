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
        CaseFile(id: "goat", title: tr("The Laundry Goat"), claim: tr("{a} says {b}'s goat ate their laundry off the line. All of it. Even the fancy socks."), defense: tr("{b} says the goat was provoked. Those socks were very loud."), compromise: tr("{b} buys new socks, and {a} builds a goat-proof fence.")),
        CaseFile(id: "drums", title: tr("Midnight Drums"), claim: tr("{a} says {b} practices the drums at midnight, every night."), defense: tr("{b} says midnight is the only time the drums feel right."), compromise: tr("Drums are allowed until nine o'clock. Not one minute later.")),
        CaseFile(id: "apples", title: tr("The Apple Tree"), claim: tr("{a} says {b}'s apple tree drops apples all over their yard."), defense: tr("{b} says {a} eats every single one of those apples."), compromise: tr("They share the apples. Pie for both houses.")),
        CaseFile(id: "pie", title: tr("The Stolen Recipe"), claim: tr("{a} says {b} copied their prize-winning pie recipe."), defense: tr("{b} says everybody puts cinnamon in pie. That's not stealing, that's pie."), compromise: tr("A bake-off rematch, and the whole town gets to judge.")),
        CaseFile(id: "parking", title: tr("The Parking Spot"), claim: tr("{a} says {b} parks right in front of their door every single day."), defense: tr("{b} says there's nowhere else to park."), compromise: tr("They take turns: odd days and even days.")),
        CaseFile(id: "ladder", title: tr("The Borrowed Ladder"), claim: tr("{a} lent {b} a ladder two years ago and never got it back."), defense: tr("{b} insists the ladder was a gift."), compromise: tr("{b} returns the ladder with a thank-you card.")),
        CaseFile(id: "singing", title: tr("The Five O'Clock Song"), claim: tr("{a} says {b}'s pet sings every morning at five."), defense: tr("{b} says their pet is simply very talented."), compromise: tr("The pet gets singing lessons, and practices after lunch.")),
        CaseFile(id: "bet", title: tr("The Unpaid Bet"), claim: tr("{a} says {b} lost a bet about the weather and won't pay up."), defense: tr("{b} says it was obviously a joke bet."), compromise: tr("Half now, and {b} buys lunch.")),
        CaseFile(id: "gnome", title: tr("The Wandering Gnome"), claim: tr("{a} says {b} moves their garden gnome every night as a prank."), defense: tr("{b} says, with a straight face, that the gnome moves by itself."), compromise: tr("The gnome gets its own little house, right between their yards.")),
        CaseFile(id: "nickname", title: tr("The Embarrassing Nickname"), claim: tr("{a} says {b} told the whole town their childhood nickname."), defense: tr("{b} says it's a cute nickname and everyone loves it."), compromise: tr("{b} says sorry in the newspaper, and the nickname is retired.")),
    ]

    static func file(_ id: String) -> CaseFile? { cases.first { $0.id == id } }
}

extension GameState {
    var courtFile: CaseFile? { courtCase.flatMap { Court.file($0.id) } }

    func fillCase(_ s: String) -> String {
        guard let c = courtCase else { return s }
        return s.replacingOccurrences(of: "{a}", with: citizen(c.plaintiff)?.name ?? tr("someone"))
            .replacingOccurrences(of: "{b}", with: citizen(c.defendant)?.name ?? tr("someone"))
    }

    func rulingLabel(_ r: Ruling) -> String {
        guard let c = courtCase else { return "" }
        let a = citizen(c.plaintiff)?.name ?? tr("them"), b = citizen(c.defendant)?.name ?? tr("them")
        switch r {
        case .plaintiff: return tr("Rule for \(a)")
        case .defendant: return tr("Rule for \(b)")
        case .compromise: return tr("Find a middle ground: ") + fillCase(courtFile?.compromise ?? "")
        case .dismiss: return tr("Throw the case out")
        }
    }

    func rulingHint(_ r: Ruling) -> String {
        switch r {
        case .plaintiff, .defendant: return tr("The winner will love you. The other one won't.")
        case .compromise: return tr("Nobody gets everything, but both feel heard.")
        case .dismiss: return tr("Neither of them will be happy.")
        }
    }

    mutating func judge(_ r: Ruling) -> ActionResult {
        guard let c = courtCase, let f = courtFile, let a = citizen(c.plaintiff), let b = citizen(c.defendant) else {
            courtCase = nil
            return ActionResult(ok: false, message: tr("There's no case today."))
        }
        func hurt(_ who: Citizen) -> Int { who.personality == .grumpy ? -9 : -6 }
        let line: String
        switch r {
        case .plaintiff:
            change(a.id) { $0.friendship = min(100, $0.friendship + 7) }
            change(b.id) { $0.friendship = max(0, $0.friendship + hurt(b)) }
            line = tr("You rule for \(a.name). \(a.name) cheers. \(b.name) storms out of the room.")
            lastRuling = tr("Court news: in the case of \(f.title), the mayor ruled for \(a.name). \(b.name) says they'll remember this.")
        case .defendant:
            change(b.id) { $0.friendship = min(100, $0.friendship + 7) }
            change(a.id) { $0.friendship = max(0, $0.friendship + hurt(a)) }
            line = tr("You rule for \(b.name). \(b.name) breathes a big sigh of relief. \(a.name) can't believe it.")
            lastRuling = tr("Court news: in the case of \(f.title), the mayor sided with \(b.name). \(a.name) is still fuming.")
        case .compromise:
            change(a.id) { $0.friendship = min(100, $0.friendship + 3) }
            change(b.id) { $0.friendship = min(100, $0.friendship + 3) }
            modifiers.append(Modifier(text: tr("A fair mayor"), happiness: 2, daysLeft: 3))
            line = tr("You find a middle ground. \(fillCase(f.compromise)) \(a.name) and \(b.name) shake hands. Reluctantly, but they do.")
            lastRuling = tr("Court news: in the case of \(f.title), the mayor found a fair middle ground. \(fillCase(f.compromise))")
        case .dismiss:
            change(a.id) { $0.friendship = max(0, $0.friendship - 3) }
            change(b.id) { $0.friendship = max(0, $0.friendship - 2) }
            line = tr("You throw the case out. \"Work it out yourselves.\" Neither of them looks happy.")
            lastRuling = tr("Court news: the mayor threw out the case of \(f.title). Nobody knows who was right.")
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
            report.lines.append(tr("You never showed up to court for \(courtFile?.title ?? tr("the case")). Both sides are annoyed."))
            lastRuling = tr("Court news: the mayor skipped court. The case of \(courtFile?.title ?? tr("the case")) is still unsolved.")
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
        report.lines.append(tr("Court day! \(a.name) is bringing \(b.name) to court over \(f.title.lowercased()). Hear the case in the Town Hall, under Court, within \(days(Court.waitDays))."))
    }
}
