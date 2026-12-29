import Foundation

// MARK: - The town next door, run by the computer

struct Neighbor: Codable, Equatable {
    var name: String
    var mayor: String
    var population: Int
    var happiness: Int
    var relation = 50
    var lastVisit = 0
    var tradeDay = 0
    var lastContest: Int?
    var contestWins = 0
    var contestLosses = 0
    var pact = false
}

enum NeighborAction: String, CaseIterable, Identifiable {
    case visit, gift
    var id: String { rawValue }
}

enum Neighbors {
    static let unlockLevel = 2
    static let contestEvery = 10
    static let giftCost = 50
    static let pactAt = 80
    static let tradeAt = 40

    static func names(_ theme: ThemeID) -> [String] {
        switch theme {
        case .farm: return [tr("Maple Hollow"), tr("Brookfield")]
        case .space: return [tr("Nova Station"), tr("Red Ridge Colony")]
        case .city: return [tr("Harbor City"), tr("Westbrook")]
        case .ocean: return [tr("Kelp Hollow"), tr("Pearl Reef")]
        case .haunted: return [tr("Gloomwood"), tr("Ravenmoor")]
        }
    }

    static let mayors = [tr("Mayor Bellweather"), tr("Mayor Quill"), tr("Mayor Okafor"), tr("Mayor Lindqvist"), tr("Mayor Moreau"), tr("Mayor Tanaka")]
}

extension GameState {
    func relationWord(_ n: Neighbor) -> String {
        switch n.relation {
        case 80...: return n.pact ? tr("sister towns") : tr("close friends")
        case 60...: return tr("friendly")
        case 40...: return tr("polite")
        case 20...: return tr("a bit frosty")
        default: return tr("not talking to you")
        }
    }

    func describe(_ n: Neighbor) -> String {
        tr("\(n.name), led by \(n.mayor). \(n.population) \(info.people), \(happinessWord(Double(n.happiness))). You're \(relationWord(n)), \(n.relation) of 100.")
            + (n.contestWins + n.contestLosses > 0 ? tr(" Contests: you won \(n.contestWins), they won \(n.contestLosses).") : "")
    }

    mutating func changeNeighbor(_ body: (inout Neighbor) -> Void) {
        guard var n = neighbor else { return }
        body(&n)
        n.relation = min(100, max(0, n.relation))
        neighbor = n
    }

    func neighborCheck(_ a: NeighborAction) -> String? {
        guard let n = neighbor else { return tr("No neighbor yet.") }
        if n.lastVisit == day { return tr("You already reached out to \(n.name) today.") }
        if a == .gift && stock.coins < Neighbors.giftCost { return tr("A gift costs \(Neighbors.giftCost) \(info.coins).") }
        return nil
    }

    mutating func neighborAct(_ a: NeighborAction) -> ActionResult {
        let today = day
        if let problem = neighborCheck(a) { return ActionResult(ok: false, message: problem) }
        guard let n = neighbor else { return ActionResult(ok: false, message: tr("No neighbor yet.")) }
        switch a {
        case .visit:
            changeNeighbor { $0.relation += 5; $0.lastVisit = today }
            let chats = [tr("\(n.mayor) shows you their new \(info.building(.park).name). It's... nice. Not as nice as yours."),
                         tr("You and \(n.mayor) swap stories about grumpy residents. You laugh a lot."),
                         tr("\(n.mayor) asks for your secret to a happy town. You just smile.")]
            return ActionResult(ok: true, message: tr("You visit \(n.name). ") + chats[(day + n.population) % chats.count])
        case .gift:
            stock.coins -= Neighbors.giftCost
            changeNeighbor { $0.relation += 12; $0.lastVisit = today }
            return ActionResult(ok: true, message: tr("You send \(n.name) a basket of the best things from \(townName). \(n.mayor) sends a thank-you note right away."))
        }
    }

    /// Two deals a day, better than the market's. A sister-town pact makes them better still.
    func neighborDeals() -> [(give: Resources, get: Resources)] {
        let all: [(Resources, Resources)] = [
            (Resources(food: 30), Resources(materials: 35)),
            (Resources(materials: 30), Resources(food: 35)),
            (Resources(materials: 25), Resources(coins: 45)),
            (Resources(coins: 60), Resources(food: 40)),
            (Resources(food: 30), Resources(coins: 45)),
            (Resources(coins: 60), Resources(materials: 40)),
        ]
        let scale = deliveryScale * ((neighbor?.pact ?? false) ? 1.2 : 1)
        return [all[day % all.count], all[(day + 3) % all.count]].map { ($0.0.scaled(deliveryScale), $0.1.scaled(scale)) }
    }

    func neighborTradeCheck(_ index: Int) -> String? {
        guard let n = neighbor else { return tr("No neighbor yet.") }
        if n.relation < Neighbors.tradeAt { return tr("\(n.name) won't trade until you're on better terms, \(n.relation) of \(Neighbors.tradeAt).") }
        if n.tradeDay == day { return tr("One trade with \(n.name) a day.") }
        let deal = neighborDeals()[index]
        return stock.covers(deal.give) ? nil : tr("Need \(info.describe(stock.shortfall(for: deal.give))) more.")
    }

    mutating func neighborTrade(_ index: Int) -> ActionResult {
        let today = day
        if let problem = neighborTradeCheck(index) { return ActionResult(ok: false, message: problem) }
        let deal = neighborDeals()[index]
        stock = stock - deal.give + deal.get
        changeNeighbor { $0.tradeDay = today; $0.relation += 2 }
        return ActionResult(ok: true, message: tr("Traded \(info.describe(deal.give)) for \(info.describe(deal.get)) with \(neighbor?.name ?? tr("your neighbor"))."))
    }

    var contestReadyIn: Int {
        guard let last = neighbor?.lastContest else { return 0 }
        return max(0, last + Neighbors.contestEvery - day)
    }

    var townScore: Int {
        population + Int(happiness) * 2 + buildings.reduce(0) { $0 + $1.level } * 3
    }

    mutating func holdContest() -> ActionResult {
        let today = day
        guard let n = neighbor else { return ActionResult(ok: false, message: tr("No neighbor yet.")) }
        if contestReadyIn > 0 { return ActionResult(ok: false, message: tr("The next contest is in \(days(contestReadyIn)).")) }
        let mine = Double(townScore) * (0.9 + roll() * 0.2)
        let theirs = Double(n.population + n.happiness * 2 + n.population / 2) * (0.9 + roll() * 0.2)
        let what = [tr("best-looking town"), tr("happiest town"), tr("tastiest food"), tr("best parade")][(day / 3) % 4]
        if mine >= theirs {
            let prize = Resources(coins: 80 + 40 * townLevel)
            stock = stock + prize
            modifiers.append(Modifier(text: tr("Won the town contest"), happiness: 6, daysLeft: 3))
            changeNeighbor { $0.lastContest = today; $0.contestWins += 1; $0.relation -= n.pact ? 0 : 2 }
            if (neighbor?.contestWins ?? 0) >= 3 { grant(.townChampion) }
            return ActionResult(ok: true, message: tr("Contest for the \(what): \(townName) wins! The judges hand you a trophy and \(info.describe(prize)). \(n.mayor) shakes your hand, a little too hard."))
        }
        modifiers.append(Modifier(text: tr("Lost the town contest"), happiness: -3, daysLeft: 2))
        changeNeighbor { $0.lastContest = today; $0.contestLosses += 1; $0.relation += 3 }
        return ActionResult(ok: false, message: tr("Contest for the \(what): \(n.name) wins this time. \(n.mayor) is a good winner, and buys everyone lunch. Next time!"))
    }

    func pactCheck() -> String? {
        guard let n = neighbor else { return tr("No neighbor yet.") }
        if n.pact { return tr("You're already sister towns.") }
        return n.relation >= Neighbors.pactAt ? nil : tr("Become closer first, \(n.relation) of \(Neighbors.pactAt).")
    }

    mutating func signPact() -> ActionResult {
        if let problem = pactCheck() { return ActionResult(ok: false, message: problem) }
        changeNeighbor { $0.pact = true }
        grant(.sisterTowns)
        modifiers.append(Modifier(text: tr("Sister towns"), happiness: 5, daysLeft: 4))
        return ActionResult(ok: true, message: tr("You and \(neighbor?.mayor ?? tr("their mayor")) sign the sister-town pact! Better trades from now on, and they'll help when you need it."))
    }

    mutating func neighborDay(into report: inout DayReport) {
        let tomorrow = day + 1
        guard var n = neighbor else {
            guard townLevel >= Neighbors.unlockLevel else { return }
            let names = Neighbors.names(theme)
            let name = names[Int(roll() * 2) % 2]
            neighbor = Neighbor(name: name, mayor: Neighbors.mayors[Int(roll() * Double(Neighbors.mayors.count)) % Neighbors.mayors.count],
                                population: max(10, Int(Double(population) * 0.9)), happiness: 60)
            report.lines.append(tr("\(townName) has grown big enough to get noticed. Meet your neighbor, \(name)! Visit, trade and compete on the Town tab."))
            report.goodNews = true
            return
        }
        // They grow along with you, so it stays a close race.
        let target = Int(Double(population) * (0.85 + roll() * 0.3))
        n.population = max(10, n.population + (target - n.population) / 5)
        n.happiness = min(88, max(40, n.happiness + Int(roll() * 7) - 3))
        if tomorrow - n.lastVisit > 10 && roll() < 0.3 { n.relation = max(0, n.relation - 1) }
        neighbor = n
        guard roll() < 0.08 else { return }
        if n.pact {
            let gift = Resources(food: 20 + 5 * townLevel, materials: 20 + 5 * townLevel)
            stock = stock + gift
            report.lines.append(tr("Your sister town \(n.name) sent a gift: \(info.describe(gift))."))
            report.goodNews = true
        } else if n.relation >= 60 {
            modifiers.append(Modifier(text: tr("\(n.name)'s fair"), happiness: 4, daysLeft: 2))
            report.lines.append(tr("\(n.name) invited everyone to their fair. Your \(info.people) had a great time."))
        } else if n.relation < 25, population > 20 {
            population -= 2
            report.lines.append(tr("\(n.name) put up signs offering free homes. 2 of your \(info.people) moved there. Maybe visit and make friends?"))
            report.badNews = true
        }
    }
}
