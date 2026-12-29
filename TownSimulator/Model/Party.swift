import Foundation

/// A party at the mayor's place. You pick who comes, and who stays home.
struct Party: Codable, Equatable {
    var guests: [Int]
    var danced: [Int] = []
    var toasted = false
    var fed = false
    var games = 0
    /// How much fun everyone is having, 0 to 100.
    var fun = 40
    var sentHome: [Int] = []
}

enum Parties {
    static let cooldown = 3
    static let baseCost = 20
    static let costPerGuest = 4
    static let maxGames = 3

    static func cost(guests: Int) -> Int { baseCost + costPerGuest * guests }

    static let games = [tr("musical chairs"), tr("charades"), tr("karaoke"), tr("limbo"), tr("a dance-off"), tr("pin the tail on the donkey")]

    static func funWord(_ fun: Int) -> String {
        switch fun {
        case ..<25: return tr("Pretty awkward")
        case ..<45: return tr("A bit quiet")
        case ..<65: return tr("Getting fun")
        case ..<85: return tr("A great party")
        default: return tr("The best party ever")
        }
    }
}

extension GameState {
    var partyReadyIn: Int {
        guard let last = lastParty else { return 0 }
        return max(0, last + Parties.cooldown - day)
    }

    func guests() -> [Citizen] { (party?.guests ?? []).compactMap { citizen($0) } }

    func partyCheck(guests count: Int) -> String? {
        if party != nil { return tr("A party is already going.") }
        if partyReadyIn > 0 { return tr("You need a rest after the last one. Ready in \(days(partyReadyIn)).") }
        if count == 0 { return tr("Invite at least one person.") }
        let cost = Parties.cost(guests: count)
        if stock.coins < cost { return tr("This party costs \(cost) \(info.coins). Need \(cost - stock.coins) more.") }
        return nil
    }

    mutating func startParty(guests ids: [Int]) -> ActionResult {
        let list = ids.filter { citizen($0) != nil }
        if let problem = partyCheck(guests: list.count) { return ActionResult(ok: false, message: problem) }
        stock.coins -= Parties.cost(guests: list.count)
        lastParty = day
        let people = list.compactMap { citizen($0) }
        var fun = 35 + min(20, people.count * 2)
        fun += people.filter { $0.personality == .cheerful }.count * 5
        fun -= people.filter { $0.personality == .grumpy }.count * 3
        party = Party(guests: list, fun: min(100, max(5, fun)))
        var message = tr("The music starts! \(people.count) \(people.count == 1 ? tr("guest is") : tr("guests are")) at your place.")
        if people.count == self.people.count {
            message += tr(" The whole town came!")
            if people.count >= 8 { grant(.wholeTownParty) }
        }
        if let p = people.first(where: { $0.romance != .none }) { message += tr(" \(p.name) arrives first and gives you a big hug.") }
        if let grump = people.first(where: { $0.personality == .grumpy }) { message += tr(" \(grump.name) stands in the corner with a drink, judging the playlist.") }
        message += tr(" The party is: \(Parties.funWord(party!.fun)).")
        return ActionResult(ok: true, message: message)
    }

    private mutating func addFun(_ n: Int) {
        guard var p = party else { return }
        p.fun = min(100, max(0, p.fun + n))
        party = p
    }

    /// Something that happens between two guests, for color.
    private mutating func moment() -> String? {
        let list = guests()
        guard list.count >= 2, roll() < 0.6 else { return nil }
        let a = list[Int(roll() * Double(list.count)) % list.count]
        let others = list.filter { $0.id != a.id }
        let b = others[Int(roll() * Double(others.count)) % others.count]
        let lines = [
            tr("\(a.name) and \(b.name) are laughing about something in the kitchen."),
            tr("\(a.name) spilled punch on \(b.name)'s shoes. Oops."),
            tr("\(a.name) is teaching \(b.name) a dance move. It's not going well."),
            tr("\(a.name) and \(b.name) just found out they both love \(hobby(a))."),
            tr("\(a.name) turned the music up. \(b.name) cheered."),
            tr("\(a.name) is telling \(b.name) a very long story."),
        ]
        return lines[Int(roll() * Double(lines.count)) % lines.count]
    }

    mutating func danceWith(_ id: Int) -> ActionResult {
        guard let p = party, p.guests.contains(id), let c = citizen(id) else { return ActionResult(ok: false, message: tr("They're not at the party.")) }
        if p.danced.contains(id) { return ActionResult(ok: false, message: tr("You already danced with \(c.name). Give someone else a turn!")) }
        var gain = 6
        var line: String
        switch (c.romance, c.personality) {
        case (.partner, _), (.dating, _):
            gain = 10
            line = tr("You and \(c.name) slow dance in the middle of the room. Everyone goes aww.")
        case (_, .shy):
            gain = c.friendship >= 60 ? 8 : 3
            line = c.friendship >= 60 ? tr("\(c.name) is nervous at first, then can't stop smiling.") : tr("\(c.name) turns red and dances very, very carefully.")
        case (_, .grumpy):
            line = tr("\(c.name) says: I don't dance. Then dances anyway. Pretty well, actually.")
        case (_, .cheerful):
            gain = 8
            line = tr("\(c.name) spins you around and laughs the whole time.")
        case (_, .dreamy):
            line = tr("\(c.name) dances like nobody's watching. Everyone is watching.")
        case (_, .ambitious):
            line = tr("\(c.name) has clearly practiced. They lead the whole time.")
        }
        change(id) { $0.friendship += gain }
        party?.danced.append(id)
        addFun(5)
        var message = line
        if let m = moment() { message += " \(m)" }
        return ActionResult(ok: true, message: message)
    }

    mutating func toast() -> ActionResult {
        guard let p = party else { return ActionResult(ok: false, message: tr("There's no party.")) }
        if p.toasted { return ActionResult(ok: false, message: tr("You already gave a toast. Once is plenty!")) }
        party?.toasted = true
        for g in p.guests { change(g) { $0.friendship += 2 } }
        addFun(10)
        return ActionResult(ok: true, message: tr("You raise your glass: To \(townName), and to everyone in this room! Everyone cheers and clinks glasses."))
    }

    var partyFoodCost: Int { max(5, (party?.guests.count ?? 0) * 2) }

    mutating func serveFood() -> ActionResult {
        guard let p = party else { return ActionResult(ok: false, message: tr("There's no party.")) }
        if p.fed { return ActionResult(ok: false, message: tr("Everyone is already full.")) }
        guard stock.food >= partyFoodCost else { return ActionResult(ok: false, message: tr("You need \(partyFoodCost) \(info.food) to feed everyone.")) }
        stock.food -= partyFoodCost
        party?.fed = true
        addFun(10)
        let fans = guests().filter { $0.personality == .grumpy }
        for f in fans { change(f.id) { $0.friendship += 3 } }
        var message = tr("You bring out a big spread of \(info.food). The snack table is the most popular spot in the house.")
        if let f = fans.first { message += tr(" Even \(f.name) looks happy now.") }
        return ActionResult(ok: true, message: message)
    }

    mutating func partyGame() -> ActionResult {
        guard let p = party else { return ActionResult(ok: false, message: tr("There's no party.")) }
        if p.games >= Parties.maxGames { return ActionResult(ok: false, message: tr("Everyone's worn out from games. Try dancing instead.")) }
        let list = guests()
        guard let winner = list.randomElementSeeded(&self) else { return ActionResult(ok: false, message: tr("Nobody to play with.")) }
        let game = Parties.games[(day + p.games * 2 + list.count) % Parties.games.count]
        party?.games += 1
        change(winner.id) { $0.friendship += 4 }
        addFun(8)
        var message = tr("Time for \(game)! ")
        if game == tr("karaoke") {
            message += winner.personality == .shy
                ? tr("\(winner.name) gets pushed up to sing, and surprises everyone with an amazing voice!")
                : tr("\(winner.name) grabs the microphone and sings their heart out. The crowd loves it.")
        } else {
            message += tr("\(winner.name) wins and does a victory dance.")
        }
        if let m = moment() { message += " \(m)" }
        return ActionResult(ok: true, message: message)
    }

    /// For the boring ones who made it in anyway.
    mutating func sendHome(_ id: Int) -> ActionResult {
        guard let p = party, p.guests.contains(id), let c = citizen(id) else { return ActionResult(ok: false, message: tr("They're not at the party.")) }
        party?.guests.removeAll { $0 == id }
        party?.sentHome.append(id)
        change(id) { $0.friendship -= c.romance != .none ? 20 : 10 }
        let funChange = c.personality == .grumpy ? 6 : -4
        addFun(funChange)
        let line = funChange > 0 ? tr("The room feels lighter already.") : tr("A few guests look at each other awkwardly.")
        return ActionResult(ok: true, message: tr("You ask \(c.name) to head home. They grab their coat and leave. \(line)"))
    }

    mutating func endParty() -> ActionResult {
        guard let p = party else { return ActionResult(ok: false, message: tr("There's no party.")) }
        let bonus = 3 + p.fun / 20
        for g in p.guests { change(g) { $0.friendship += bonus } }
        // Friends who weren't invited notice.
        let invited = Set(p.guests + p.sentHome)
        let leftOut = people.filter { !invited.contains($0.id) && ($0.friendship >= 40 || $0.romance != .none) }
        for c in leftOut { change(c.id) { $0.friendship -= c.romance != .none ? 12 : 3 } }
        let mood = max(1, p.fun / 15)
        modifiers.append(Modifier(text: tr("Talk of the mayor's party"), happiness: mood, daysLeft: 2))
        party = nil
        var message = tr("The party is over. It was \(Parties.funWord(p.fun).lowercased()). Everyone who stayed had fun and likes you more.")
        if let hurt = leftOut.first(where: { $0.romance != .none }) {
            message += tr(" But \(hurt.name) heard about it and is really hurt you didn't invite them.")
        } else if !leftOut.isEmpty {
            let names = leftOut.prefix(3).map(\.name).joined(separator: ", ")
            message += tr(" \(names)\(leftOut.count > 3 ? tr(" and others") : "") heard about it and feel a little left out.")
        }
        return ActionResult(ok: true, message: message)
    }
}
