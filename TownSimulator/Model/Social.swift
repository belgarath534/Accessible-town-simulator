import Foundation

// MARK: - Residents you can get to know

enum Personality: String, Codable, CaseIterable {
    case cheerful, grumpy, shy, dreamy, ambitious

    var word: String { rawValue }
}

enum Romance: String, Codable {
    case none, dating, partner
}

struct Citizen: Codable, Identifiable, Equatable {
    var id: Int
    var name: String
    var role: String
    var personality: Personality
    /// Which of the world's three gifts they like best.
    var favoriteGift: Int
    var friendship = 10
    var romance = Romance.none
    var lastTalk = 0
    var lastGift = 0
    var lastDate = 0
    var dates = 0
    var joinedDay = 1
}

struct Gift {
    var name: String
    var cost: Int
}

// MARK: - Things to do in special buildings

enum ResearchID: String, Codable, CaseIterable {
    case farming, materials, power, trade, homes, joy
}

struct ResearchJob: Codable, Equatable {
    var id: ResearchID
    var daysLeft: Int
}

enum Trade: Int, CaseIterable {
    case sellFood, sellMaterials, buyFood, buyMaterials
}

enum Social {
    static let maxCitizens = 24
    static let giftCooldown = 1
    static let dateCost = 30
    static let festivalCost = 80
    static let festivalCooldown = 5

    /// Extra names, after the world's own, so a big town never runs out.
    static let moreNames = ["Ava", "Noah", "Lina", "Omar", "Zoe", "Ezra", "Mila", "Hugo", "Sara", "Ravi",
                            "Lucia", "Felix", "Amara", "Jonas", "Elena", "Tariq", "Hana", "Diego", "Ines", "Kofi",
                            "Lea", "Mateo", "Yuki", "Bruno"]

    static func gifts(_ theme: ThemeID) -> [Gift] {
        switch theme {
        case .farm: return [Gift(name: "Fresh flowers", cost: 15), Gift(name: "Apple pie", cost: 20), Gift(name: "A new fishing rod", cost: 35)]
        case .space: return [Gift(name: "A real Earth plant", cost: 15), Gift(name: "Space ice cream", cost: 20), Gift(name: "A telescope", cost: 35)]
        case .city: return [Gift(name: "Flowers", cost: 15), Gift(name: "Fancy coffee", cost: 20), Gift(name: "Concert tickets", cost: 35)]
        case .ocean: return [Gift(name: "A shiny shell", cost: 15), Gift(name: "Kelp candy", cost: 20), Gift(name: "A glowing pearl necklace", cost: 35)]
        }
    }

    static func friendshipWord(_ c: Citizen) -> String {
        switch c.romance {
        case .partner: return "Your partner"
        case .dating: return "Dating you"
        case .none: break
        }
        switch c.friendship {
        case ..<20: return "Stranger"
        case ..<40: return "Acquaintance"
        case ..<60: return "Friend"
        case ..<80: return "Good friend"
        default: return "Best friend"
        }
    }

    static func researchName(_ r: ResearchID, _ info: ThemeInfo) -> String {
        switch r {
        case .farming: return "Better \(info.food)"
        case .materials: return "Stronger \(info.materials)"
        case .power: return "Clean \(info.energy)"
        case .trade: return "Trade routes"
        case .homes: return "Cozier homes"
        case .joy: return "Happy town"
        }
    }

    static func researchAbout(_ r: ResearchID, _ info: ThemeInfo) -> String {
        switch r {
        case .farming: return "Every \(info.building(.foodMaker).name) makes 15 percent more \(info.food)."
        case .materials: return "Every \(info.building(.materialMaker).name) makes 15 percent more \(info.materials)."
        case .power: return "Every \(info.building(.energyMaker).name) makes 20 percent more \(info.energy)."
        case .trade: return "Shops and trading earn 15 percent more \(info.coins)."
        case .homes: return "Every home fits 15 percent more \(info.people)."
        case .joy: return "Everyone in town is a little happier, for good."
        }
    }

    static func researchCost(_ r: ResearchID) -> (coins: Int, days: Int) {
        switch r {
        case .farming, .materials, .power: return (150, 4)
        case .trade, .joy: return (220, 5)
        case .homes: return (280, 6)
        }
    }

    static func tradeText(_ t: Trade, _ info: ThemeInfo) -> (give: Resources, get: Resources, label: String) {
        switch t {
        case .sellFood:
            return (Resources(food: 20), Resources(coins: 25), "Sell 20 \(info.food) for 25 \(info.coins)")
        case .sellMaterials:
            return (Resources(materials: 20), Resources(coins: 30), "Sell 20 \(info.materials) for 30 \(info.coins)")
        case .buyFood:
            return (Resources(coins: 40), Resources(food: 20), "Buy 20 \(info.food) for 40 \(info.coins)")
        case .buyMaterials:
            return (Resources(coins: 50), Resources(materials: 20), "Buy 20 \(info.materials) for 50 \(info.coins)")
        }
    }
}

extension GameState {
    // MARK: - People

    var people: [Citizen] { citizens ?? [] }

    var partner: Citizen? { people.first { $0.romance == .partner } }

    var targetCitizenCount: Int { min(Social.maxCitizens, 3 + population / 6) }

    /// Adds named residents as the town grows. Returns lines for the news.
    mutating func updateCitizens() -> [String] {
        // A town saved before residents existed gets them all at once, without a pile of news.
        let quiet = citizens == nil
        var list = people
        var lines: [String] = []
        let names = info.residentNames + Social.moreNames
        while list.count < targetCitizenCount {
            let used = Set(list.map(\.name))
            guard let name = names.first(where: { !used.contains($0) }) else { break }
            let roles = info.residentRoles
            let c = Citizen(id: nextID, name: name,
                            role: roles[Int(roll() * Double(roles.count)) % roles.count],
                            personality: Personality.allCases[Int(roll() * 5) % 5],
                            favoriteGift: Int(roll() * 3) % 3,
                            joinedDay: day)
            nextID += 1
            list.append(c)
            if day > 1 && !quiet { lines.append("\(c.name) the \(c.role) moved in. Say hi on the People tab.") }
        }
        citizens = list
        if quiet && day > 1 { lines.append("Meet your \(info.people)! \(list.count) of them are waiting to say hi on the People tab.") }
        return lines
    }

    func citizen(_ id: Int) -> Citizen? { people.first { $0.id == id } }

    private mutating func change(_ id: Int, _ body: (inout Citizen) -> Void) {
        guard var list = citizens, let i = list.firstIndex(where: { $0.id == id }) else { return }
        body(&list[i])
        list[i].friendship = min(100, max(0, list[i].friendship))
        citizens = list
    }

    func describe(_ c: Citizen) -> String {
        var s = "\(c.name), the \(c.personality.word) \(c.role). \(Social.friendshipWord(c))"
        if c.romance == .none { s += ", friendship \(c.friendship) of 100" }
        s += "."
        if c.lastTalk == day { s += " Talked today." }
        return s
    }

    func canTalk(_ c: Citizen) -> Bool { c.lastTalk != day }

    /// What they say. Talking once a day raises friendship, and they often mention what the town needs.
    mutating func talk(_ id: Int) -> ActionResult {
        let today = day
        guard let c = citizen(id) else { return ActionResult(ok: false, message: "They moved away.") }
        let line = talkLine(c)
        if c.lastTalk == day {
            return ActionResult(ok: true, message: "\(c.name): \(line) You already talked today, so your friendship stays the same.")
        }
        let gain = c.personality == .shy ? 6 : c.personality == .grumpy ? 3 : 4
        change(id) { $0.friendship += gain; $0.lastTalk = today }
        var message = "\(c.name): \(line)"
        if let now = citizen(id), Social.friendshipWord(now) != Social.friendshipWord(c) {
            message += " You and \(c.name) are now: \(Social.friendshipWord(now))."
        }
        return ActionResult(ok: true, message: message)
    }

    func talkLine(_ c: Citizen) -> String {
        let e = economy()
        let hello: String
        switch c.personality {
        case .cheerful: hello = "Oh, hi mayor!"
        case .grumpy: hello = "Hmph. Oh, it's you."
        case .shy: hello = "Um... hi."
        case .dreamy: hello = "Oh, hello there..."
        case .ambitious: hello = "Mayor! Just who I wanted to see."
        }

        if c.romance == .partner {
            let lines = ["I was hoping you'd come by. I missed you today.", "Every day in \(townName) is better with you.",
                         "Don't work too hard, okay? The town is lucky to have you, and so am I."]
            return "\(hello) \(lines[(day + c.id) % lines.count])"
        }
        if c.romance == .dating {
            let lines = ["I keep thinking about our last date.", "Want to go somewhere nice soon?", "You make me smile, you know that?"]
            return "\(hello) \(lines[(day + c.id) % lines.count])"
        }

        // Hints about the town come first, in their own voice.
        if let r = request, r.citizenID == c.id {
            return "\(hello) Did you think about my idea? \(goalText(r.goal).prefix(1).uppercased() + goalText(r.goal).dropFirst())"
        }
        var hints: [String] = []
        if stock.food + e.net.food * 3 < 0 || e.net.food < 0 {
            hints.append("We're running low on \(info.food). Another \(info.building(.foodMaker).name) would really help.")
        }
        if e.energyShort { hints.append("Everything keeps slowing down. We need more \(info.energy). Maybe a \(info.building(.energyMaker).name)?") }
        if population >= e.housing { hints.append("My cousin wants to move here, but every home is full.") }
        if e.unemployed > max(2, population / 4) { hints.append("Lots of \(info.people) are looking for work these days.") }
        if happiness < 45 { hints.append("People seem down lately. A \(info.building(.park).name) or a festival would cheer everyone up.") }
        if buildings.count >= landLimit { hints.append("The town feels crowded. Could we buy more land?") }
        if !hints.isEmpty && (day + c.id) % 3 != 0 {
            return "\(hello) \(hints[(day + c.id) % hints.count])"
        }

        let small: [String]
        switch c.personality {
        case .cheerful: small = ["What a lovely day in \(townName)!", "I love living here. Thanks for everything you do!", "I made a new friend at work today!"]
        case .grumpy: small = ["The noise from the \(info.building(.materialMaker).name) kept me up all night.", "Back in my day, \(townName) was half this size. I suppose it's better now.", "Fine. Things are fine. Don't tell anyone I said so."]
        case .shy: small = ["I like the quiet corners of town...", "Thanks for talking to me. Not many people do.", "I've been reading a lot lately."]
        case .dreamy: small = ["Do you ever look up and wonder what's out there?", "I had the strangest dream about \(townName) last night.", "I think the music in this town is beautiful."]
        case .ambitious: small = ["One day I'll run the biggest \(info.building(.market).name) in town!", "I've got big plans, mayor. Big plans.", "Hard work pays off. Look at this town!"]
        }
        var line = small[(day + c.id) % small.count]
        if c.friendship >= 80 { line += " You're one of my best friends, you know." }
        return "\(hello) \(line)"
    }

    func giftCheck(_ c: Citizen, _ index: Int) -> String? {
        let gift = Social.gifts(theme)[index]
        if c.lastGift == day { return "You already gave \(c.name) a gift today." }
        if stock.coins < gift.cost { return "Need \(gift.cost - stock.coins) more \(info.coins)." }
        return nil
    }

    mutating func give(_ id: Int, gift index: Int) -> ActionResult {
        let today = day
        guard let c = citizen(id) else { return ActionResult(ok: false, message: "They moved away.") }
        if let problem = giftCheck(c, index) { return ActionResult(ok: false, message: problem) }
        let gift = Social.gifts(theme)[index]
        stock.coins -= gift.cost
        let loved = c.favoriteGift == index
        change(id) { $0.friendship += loved ? 12 : 5; $0.lastGift = today }
        let reaction = loved ? "\(c.name) loves it! It's their favorite." : "\(c.name) says thank you."
        return ActionResult(ok: true, message: "You gave \(c.name) \(gift.name.lowercased()). \(reaction)")
    }

    /// The favorite gift is a secret until you are friends.
    func knowsFavorite(_ c: Citizen) -> Bool { c.friendship >= 40 }

    // MARK: Romance

    enum DateAction: Equatable { case ask, goOut, askPartner, none }

    func dateAction(_ c: Citizen) -> DateAction {
        switch c.romance {
        case .partner: return .none
        case .dating: return c.friendship >= 90 && c.dates >= 3 ? .askPartner : .goOut
        case .none:
            if people.contains(where: { $0.romance != .none }) { return .none }
            return .ask
        }
    }

    mutating func ask(_ id: Int) -> ActionResult {
        let today = day
        guard let c = citizen(id), dateAction(c) == .ask else { return ActionResult(ok: false, message: "That's not possible right now.") }
        if c.friendship < 50 {
            return ActionResult(ok: false, message: "\(c.name) doesn't know you well enough yet. Become good friends first.")
        }
        if c.lastDate == day { return ActionResult(ok: false, message: "Give \(c.name) a little time. Try again tomorrow.") }
        let chance = Double(c.friendship - 30) / 60
        if roll() < chance {
            change(id) { $0.romance = .dating; $0.friendship += 5; $0.lastDate = today }
            return ActionResult(ok: true, message: "\(c.name) blushes and says yes! You're dating now.")
        }
        change(id) { $0.lastDate = today }
        return ActionResult(ok: false, message: "\(c.name) smiles and says: let's stay friends a little longer. Maybe another day.")
    }

    mutating func goOnDate(_ id: Int) -> ActionResult {
        let today = day
        guard let c = citizen(id), c.romance == .dating else { return ActionResult(ok: false, message: "You're not dating.") }
        if c.lastDate == day { return ActionResult(ok: false, message: "You already went out today.") }
        guard stock.coins >= Social.dateCost else { return ActionResult(ok: false, message: "A date costs \(Social.dateCost) \(info.coins).") }
        stock.coins -= Social.dateCost
        change(id) { $0.friendship += 8; $0.dates += 1; $0.lastDate = today }
        let places = [info.building(.park).name, info.building(.restaurant).name, info.building(.market).name, info.building(.museum).name]
        let place = places[(day + c.dates) % places.count]
        var message = "You and \(c.name) spent a lovely evening at the \(place)."
        if let now = citizen(id), dateAction(now) == .askPartner { message += " \(c.name) seems ready for something serious." }
        return ActionResult(ok: true, message: message)
    }

    mutating func askPartner(_ id: Int) -> ActionResult {
        guard let c = citizen(id), dateAction(c) == .askPartner else {
            return ActionResult(ok: false, message: "Go on more dates first.")
        }
        change(id) { $0.romance = .partner }
        return ActionResult(ok: true, message: "\(c.name) says yes! You're partners now. The whole town is happy for you.")
    }

    mutating func breakUp(_ id: Int) -> ActionResult {
        guard let c = citizen(id), c.romance != .none else { return ActionResult(ok: false, message: "You're not together.") }
        change(id) { $0.romance = .none; $0.friendship -= 25; $0.dates = 0 }
        return ActionResult(ok: true, message: "You and \(c.name) went separate ways. They need some space.")
    }

    // MARK: - Research

    var research: [ResearchID] { researched ?? [] }

    func has(_ r: ResearchID) -> Bool { research.contains(r) }

    func researchCheck(_ r: ResearchID) -> String? {
        if has(r) { return "Already done." }
        if finishedCount(.school) == 0 { return "Needs a \(info.building(.school).name)." }
        if let job = researching { return "Busy with \(Social.researchName(job.id, info)) for \(days(job.daysLeft))." }
        let cost = Social.researchCost(r).coins
        if stock.coins < cost { return "Need \(cost - stock.coins) more \(info.coins)." }
        return nil
    }

    mutating func startResearch(_ r: ResearchID) -> ActionResult {
        if let problem = researchCheck(r) { return ActionResult(ok: false, message: problem) }
        let cost = Social.researchCost(r)
        stock.coins -= cost.coins
        let museumHelp = finishedCount(.museum) > 0 ? 1 : 0
        researching = ResearchJob(id: r, daysLeft: max(1, cost.days - museumHelp))
        return ActionResult(ok: true, message: "Started researching \(Social.researchName(r, info)). Done in \(days(researching!.daysLeft)).")
    }

    // MARK: - Trading at shops

    var tradesLeft: Int {
        let allowed = finishedCount(.market)
        return tradeDay == day ? max(0, allowed - (tradesUsed ?? 0)) : allowed
    }

    mutating func trade(_ t: Trade) -> ActionResult {
        guard finishedCount(.market) > 0 else { return ActionResult(ok: false, message: "Needs a \(info.building(.market).name).") }
        guard tradesLeft > 0 else { return ActionResult(ok: false, message: "No trades left today. Each \(info.building(.market).name) gives one trade a day.") }
        var deal = Social.tradeText(t, info)
        if has(.trade) && deal.get.coins > 0 { deal.get.coins = Int((Double(deal.get.coins) * 1.15).rounded()) }
        guard stock.covers(deal.give) else { return ActionResult(ok: false, message: "Not enough. You need \(info.describe(deal.give)).") }
        stock = stock - deal.give + deal.get
        if tradeDay != day { tradeDay = day; tradesUsed = 0 }
        tradesUsed = (tradesUsed ?? 0) + 1
        return ActionResult(ok: true, message: "Traded \(info.describe(deal.give)) for \(info.describe(deal.get)). \(tradesLeft) trades left today.")
    }

    // MARK: - Festivals in the park

    var festivalReadyIn: Int {
        guard let last = lastFestival else { return 0 }
        return max(0, last + Social.festivalCooldown - day)
    }

    mutating func holdFestival() -> ActionResult {
        guard finishedCount(.park) > 0 else { return ActionResult(ok: false, message: "Needs a \(info.building(.park).name).") }
        if festivalReadyIn > 0 { return ActionResult(ok: false, message: "Everyone is still tired from the last one. Ready in \(days(festivalReadyIn)).") }
        guard stock.coins >= Social.festivalCost else { return ActionResult(ok: false, message: "A festival costs \(Social.festivalCost) \(info.coins).") }
        stock.coins -= Social.festivalCost
        lastFestival = day
        modifiers.append(Modifier(text: "Festival", happiness: 12, daysLeft: 3))
        if var list = citizens {
            for i in list.indices { list[i].friendship = min(100, list[i].friendship + 2) }
            citizens = list
        }
        return ActionResult(ok: true, message: "The whole town came to the festival! Music, food and dancing. Happiness up for 3 days, and everyone likes you a little more.")
    }

    // MARK: - Daily changes, called by endDay

    mutating func socialDay(into report: inout DayReport) {
        if var job = researching {
            job.daysLeft -= 1
            if job.daysLeft <= 0 {
                researched = research + [job.id]
                researching = nil
                report.lines.append("Research finished: \(Social.researchName(job.id, info)). \(Social.researchAbout(job.id, info))")
                report.finishedSomething = true
            } else {
                researching = job
            }
        }
        report.lines.append(contentsOf: updateCitizens())
        // Close friends sometimes bring a present.
        if let friend = people.filter({ $0.friendship >= 80 || $0.romance != .none }).randomElementSeeded(&self), roll() < 0.12 {
            let present = roll() < 0.5 ? Resources(coins: 30 + 10 * townLevel) : Resources(materials: 20 + 5 * townLevel)
            stock = stock + present
            report.lines.append("\(friend.name) stopped by with a present: \(info.describe(present)).")
            report.goodNews = true
        }
    }
}

extension Array {
    func randomElementSeeded(_ g: inout GameState) -> Element? {
        isEmpty ? nil : self[Int(g.roll() * Double(count)) % count]
    }
}
