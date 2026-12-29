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
    // Added in build 4. Optional so older saves still load.
    /// How many of their life facts they've told you.
    var factsKnown: Int?
    var lastHangout: Int?
    var dreamThanked: Bool?
    /// The building you gave them a job at.
    var workplace: Int?
    // Moods. Optional so older saves still load.
    var mood: Mood?
    var moodReason: String?
    /// Upset with you until this day, after you let them down.
    var grudgeUntil: Int?
    /// Your own kid, all grown up.
    var yourKid: Bool?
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
    static let moreNames = [tr("Ava"), tr("Noah"), tr("Lina"), tr("Omar"), tr("Zoe"), tr("Ezra"), tr("Mila"), tr("Hugo"), tr("Sara"), tr("Ravi"),
                            tr("Lucia"), tr("Felix"), tr("Amara"), tr("Jonas"), tr("Elena"), tr("Tariq"), tr("Hana"), tr("Diego"), tr("Ines"), tr("Kofi"),
                            tr("Lea"), tr("Mateo"), tr("Yuki"), tr("Bruno")]

    static func gifts(_ theme: ThemeID) -> [Gift] {
        switch theme {
        case .farm: return [Gift(name: tr("Fresh flowers"), cost: 15), Gift(name: tr("Apple pie"), cost: 20), Gift(name: tr("A new fishing rod"), cost: 35)]
        case .space: return [Gift(name: tr("A real Earth plant"), cost: 15), Gift(name: tr("Space ice cream"), cost: 20), Gift(name: tr("A telescope"), cost: 35)]
        case .city: return [Gift(name: tr("Flowers"), cost: 15), Gift(name: tr("Fancy coffee"), cost: 20), Gift(name: tr("Concert tickets"), cost: 35)]
        case .ocean: return [Gift(name: tr("A shiny shell"), cost: 15), Gift(name: tr("Kelp candy"), cost: 20), Gift(name: tr("A glowing pearl necklace"), cost: 35)]
        case .haunted: return [Gift(name: tr("A black candle that smells like cookies"), cost: 15), Gift(name: tr("Pumpkin pie"), cost: 20), Gift(name: tr("A crystal ball"), cost: 35)]
        }
    }

    static func friendshipWord(_ c: Citizen) -> String {
        switch c.romance {
        case .partner: return tr("Your partner")
        case .dating: return tr("Dating you")
        case .none: break
        }
        switch c.friendship {
        case ..<20: return tr("Stranger")
        case ..<40: return tr("Acquaintance")
        case ..<60: return tr("Friend")
        case ..<80: return tr("Good friend")
        default: return tr("Best friend")
        }
    }

    static func researchName(_ r: ResearchID, _ info: ThemeInfo) -> String {
        switch r {
        case .farming: return tr("Better \(info.food)")
        case .materials: return tr("Stronger \(info.materials)")
        case .power: return tr("Clean \(info.energy)")
        case .trade: return tr("Trade routes")
        case .homes: return tr("Cozier homes")
        case .joy: return tr("Happy town")
        }
    }

    static func researchAbout(_ r: ResearchID, _ info: ThemeInfo) -> String {
        switch r {
        case .farming: return tr("Every \(info.building(.foodMaker).name) makes 15 percent more \(info.food).")
        case .materials: return tr("Every \(info.building(.materialMaker).name) makes 15 percent more \(info.materials).")
        case .power: return tr("Every \(info.building(.energyMaker).name) makes 20 percent more \(info.energy).")
        case .trade: return tr("Shops and trading earn 15 percent more \(info.coins).")
        case .homes: return tr("Every home fits 15 percent more \(info.people).")
        case .joy: return tr("Everyone in town is a little happier, for good.")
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
            return (Resources(food: 20), Resources(coins: 25), tr("Sell 20 \(info.food) for 25 \(info.coins)"))
        case .sellMaterials:
            return (Resources(materials: 20), Resources(coins: 30), tr("Sell 20 \(info.materials) for 30 \(info.coins)"))
        case .buyFood:
            return (Resources(coins: 40), Resources(food: 20), tr("Buy 20 \(info.food) for 40 \(info.coins)"))
        case .buyMaterials:
            return (Resources(coins: 50), Resources(materials: 20), tr("Buy 20 \(info.materials) for 50 \(info.coins)"))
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
            if day > 1 && !quiet { lines.append(tr("\(c.name) the \(c.role) moved in. Say hi on the People tab.")) }
        }
        citizens = list
        if quiet && day > 1 { lines.append(tr("Meet your \(info.people)! \(list.count) of them are waiting to say hi on the People tab.")) }
        return lines
    }

    func citizen(_ id: Int) -> Citizen? { people.first { $0.id == id } }

    mutating func change(_ id: Int, _ body: (inout Citizen) -> Void) {
        guard var list = citizens, let i = list.firstIndex(where: { $0.id == id }) else { return }
        body(&list[i])
        list[i].friendship = min(100, max(0, list[i].friendship))
        citizens = list
    }

    func describe(_ c: Citizen) -> String {
        var s = tr("\(c.name), the \(c.personality.word) \(c.role). \(Social.friendshipWord(c))")
        if c.romance == .none { s += tr(", friendship \(c.friendship) of 100") }
        s += "."
        if c.lastTalk == day { s += tr(" Talked today.") }
        if c.lastHangout == day { s += tr(" Spent time together today.") }
        if mood(c) != .okay { s += tr(" \(mood(c).word.prefix(1).uppercased() + mood(c).word.dropFirst()).") }
        if activePlea?.citizenID == c.id { s += tr(" Needs you right now!") }
        return s
    }

    func canTalk(_ c: Citizen) -> Bool { c.lastTalk != day }

    /// What they say. Talking once a day raises friendship, and they often mention what the town needs.
    mutating func talk(_ id: Int) -> ActionResult {
        let today = day
        guard let c = citizen(id) else { return ActionResult(ok: false, message: tr("They moved away.")) }
        let line = talkLine(c)
        if c.lastTalk == day {
            return ActionResult(ok: true, message: tr("\(c.name): \(line) You already talked today, so your friendship stays the same."))
        }
        let gain = c.personality == .shy ? 6 : c.personality == .grumpy ? 3 : 4
        change(id) { $0.friendship += gain; $0.lastTalk = today }
        var message = "\(c.name): \(line)"
        if let p = pet, (day + c.id) % 3 == 0 { message += " " + petReaction(c, p) }
        if let now = citizen(id), Social.friendshipWord(now) != Social.friendshipWord(c) {
            message += tr(" You and \(c.name) are now: \(Social.friendshipWord(now)).")
        }
        return ActionResult(ok: true, message: message)
    }

    /// How they say hello depends on who you are to them.
    func greeting(_ c: Citizen) -> String {
        let pick = (day + c.id) % 3
        // A bad mood beats everything else.
        if holdsGrudge(c) || mood(c) == .upset {
            if c.romance != .none {
                return [tr("Oh. So NOW you show up."), tr("Don't 'hey love' me. You know what you did."), tr("I'm still mad at you, you know.")][pick]
                    + (c.moodReason.map { " \($0)" } ?? "")
            }
            return [tr("Hmph. Oh, it's you."), tr("I'm not really in the mood to talk to you."), tr("What do you want?")][pick]
        }
        if mood(c) == .down {
            return c.romance != .none ? tr("Hey, love... sorry, I'm not doing great today.") : tr("Oh, hi... sorry, I'm not feeling great today.")
        }
        switch c.romance {
        case .partner:
            let lines: [String]
            switch c.personality {
            case .cheerful: lines = [tr("There you are, sweetheart!"), tr("Hey, love! I was just thinking about you!"), tr("My favorite person! Come here!")]
            case .grumpy: lines = [tr("Oh, it's you. Good. The only person I actually want to see."), tr("Took you long enough. I missed you."), tr("Hmph. Don't tell anyone I smiled when you walked in.")]
            case .shy: lines = [tr("Oh! Hi, love... I'm really happy you came."), tr("Hey, you... I saved you a seat."), tr("I was hoping it was you.")]
            case .dreamy: lines = [tr("There you are, my favorite daydream."), tr("Hello, love. The day just got brighter."), tr("I knew you'd come. I felt it.")]
            case .ambitious: lines = [tr("Hey, partner! In every sense of the word."), tr("There's my favorite mayor. My favorite person, actually."), tr("Love! Got a minute? Always for you.")]
            }
            return lines[pick]
        case .dating:
            let lines: [String]
            switch c.personality {
            case .cheerful: lines = [tr("Hey you! I was hoping I'd see you today!"), tr("Oh! Hi! You look great today."), tr("Hi! I can't stop smiling now.")]
            case .grumpy: lines = [tr("Oh. Hey. I... was hoping you'd come by."), tr("Fine, I'll admit it. I'm glad to see you."), tr("Took you long enough.")]
            case .shy: lines = [tr("Oh! H-hi... it's you."), tr("Hi... I was just thinking about you."), tr("Hey... um, you look nice today.")]
            case .dreamy: lines = [tr("There you are. I dreamed about you last night."), tr("Hi, you. Everything feels softer when you're here."), tr("Oh, hello. My heart just did a little jump.")]
            case .ambitious: lines = [tr("Hey, you! Best part of my day, right here."), tr("Look who it is. I cleared my schedule for you."), tr("Hi! I was going to come find you.")]
            }
            return lines[pick]
        case .none: break
        }
        if c.yourKid == true {
            return [tr("Hey! It's my favorite parent!"), tr("Oh hi! Did you eat today? I worry about you, you know."), tr("There you are! Want to hear about my day?")][pick]
        }
        switch (c.personality, c.friendship) {
        case (.cheerful, 60...): return tr("Hey, buddy! So good to see you!")
        case (.cheerful, _): return tr("Oh, hi mayor!")
        case (.grumpy, 60...): return tr("Oh, it's you. Good. You're alright.")
        case (.grumpy, _): return tr("Hmph. Oh, it's you.")
        case (.shy, 60...): return tr("Oh, hi! I'm glad it's you.")
        case (.shy, _): return tr("Um... hi.")
        case (.dreamy, 60...): return tr("Oh, my friend! Hello.")
        case (.dreamy, _): return tr("Oh, hello there...")
        case (.ambitious, 60...): return tr("My favorite mayor! Got a minute?")
        case (.ambitious, _): return tr("Mayor! Just who I wanted to see.")
        }
    }

    func talkLine(_ c: Citizen) -> String {
        let e = economy()
        let hello = greeting(c)

        if c.romance == .partner {
            if let h = holidayToday, day % 2 == 0 { return "\(hello) \(holidayLine(h, c))" }
            return "\(hello) \(sweetNothing(c, partner: true))"
        }
        if c.romance == .dating {
            return "\(hello) \(sweetNothing(c, partner: false))"
        }

        // Hints about the town come first, in their own voice.
        if let r = request, r.citizenID == c.id {
            return tr("\(hello) Did you think about my idea? \(goalText(r.goal).prefix(1).uppercased() + goalText(r.goal).dropFirst())")
        }
        var hints: [String] = []
        if stock.food + e.net.food * 3 < 0 || e.net.food < 0 {
            hints.append(tr("We're running low on \(info.food). Another \(info.building(.foodMaker).name) would really help."))
        }
        if e.energyShort { hints.append(tr("Everything keeps slowing down. We need more \(info.energy). Maybe a \(info.building(.energyMaker).name)?")) }
        if population >= e.housing { hints.append(tr("My cousin wants to move here, but every home is full.")) }
        if e.unemployed > max(2, population / 4) { hints.append(tr("Lots of \(info.people) are looking for work these days.")) }
        if happiness < 45 { hints.append(tr("People seem down lately. A \(info.building(.park).name) or a festival would cheer everyone up.")) }
        if buildings.count >= landLimit { hints.append(tr("The town feels crowded. Could we buy more land?")) }
        if !hints.isEmpty && (day + c.id) % 3 != 0 {
            return tr("\(hello) \(hints[(day + c.id) % hints.count])")
        }

        let small: [String]
        switch c.personality {
        case .cheerful: small = [tr("What a lovely day in \(townName)!"), tr("I love living here. Thanks for everything you do!"), tr("I made a new friend at work today!")]
        case .grumpy: small = [tr("The noise from the \(info.building(.materialMaker).name) kept me up all night."), tr("Back in my day, \(townName) was half this size. I suppose it's better now."), tr("Fine. Things are fine. Don't tell anyone I said so.")]
        case .shy: small = [tr("I like the quiet corners of town..."), tr("Thanks for talking to me. Not many people do."), tr("I've been reading a lot lately.")]
        case .dreamy: small = [tr("Do you ever look up and wonder what's out there?"), tr("I had the strangest dream about \(townName) last night."), tr("I think the music in this town is beautiful.")]
        case .ambitious: small = [tr("One day I'll run the biggest \(info.building(.market).name) in town!"), tr("I've got big plans, mayor. Big plans."), tr("Hard work pays off. Look at this town!")]
        }
        var line = (day + c.id) % 4 == 0 ? Seasons.smallTalk(season, self) : small[(day + c.id) % small.count]
        if let h = holidayToday, (day + c.id) % 2 == 0 { line = holidayLine(h, c) }
        if c.friendship >= 80 { line += tr(" You're one of my best friends, you know.") }
        return "\(hello) \(line)"
    }

    /// Something personal from the person you're with: your dates, their life, your town.
    func sweetNothing(_ c: Citizen, partner: Bool) -> String {
        var lines = [
            tr("I keep thinking about our last date."),
            tr("You make me smile, you know that?"),
            tr("Don't work too hard, okay? The town is lucky to have you, and so am I."),
            tr("I told my friends about you. They're all jealous."),
        ]
        if partner {
            lines += [tr("Every day in \(townName) is better with you."), tr("Come home early tonight? I'll make \(favoriteFood(c))."),
                      tr("Remember when we first met? You were just the new mayor. Look at us now.")]
        } else {
            lines += [tr("Want to go to the \(info.building(favoritePlace(c)).name) sometime? Just us?"), tr("I get butterflies every time you visit.")]
        }
        if partner && !kids.isEmpty {
            let k = kids[(day + c.id) % kids.count]
            lines.append([tr("\(k.name) asked when you're coming home. So did I."), tr("Did you see what \(k.name) did today? They're so much like you."), tr("The kids are asleep. Finally. Just us now.")][(day + k.id) % 3])
        }
        if let p = pet { lines.append(tr("\(p.name) waited by the door for you all day. Me too, honestly.")) }
        if c.dates > 0 { lines.append(tr("We've been on \(c.dates) \(c.dates == 1 ? tr("date") : tr("dates")) now. I loved every one.")) }
        if let job = workplace(c) { lines.append(tr("Work at the \(info.building(job.kind).name) was long today. Seeing you fixed it.")) }
        if happiness >= 70 { lines.append(tr("Everyone's so happy in town lately. You did that.")) }
        if stock.food < 20 { lines.append(tr("I'm a little worried about \(info.food). Can I help?")) }
        lines.append(tr("I was \(hobby(c)) earlier and wished you were there."))
        return lines[(day * 7 + c.id) % lines.count]
    }

    func giftCheck(_ c: Citizen, _ index: Int) -> String? {
        let gift = Social.gifts(theme)[index]
        if c.lastGift == day { return tr("You already gave \(c.name) a gift today.") }
        if stock.coins < gift.cost { return tr("Need \(gift.cost - stock.coins) more \(info.coins).") }
        return nil
    }

    mutating func give(_ id: Int, gift index: Int) -> ActionResult {
        let today = day
        guard let c = citizen(id) else { return ActionResult(ok: false, message: tr("They moved away.")) }
        if let problem = giftCheck(c, index) { return ActionResult(ok: false, message: problem) }
        let gift = Social.gifts(theme)[index]
        stock.coins -= gift.cost
        let loved = c.favoriteGift == index
        change(id) { $0.friendship += loved ? 12 : 5; $0.lastGift = today }
        let reaction = loved ? tr("\(c.name) loves it! It's their favorite.") : tr("\(c.name) says thank you.")
        return ActionResult(ok: true, message: tr("You gave \(c.name) \(gift.name.lowercased()). \(reaction)"))
    }

    /// The favorite gift is a secret until you are friends.
    func knowsFavorite(_ c: Citizen) -> Bool { c.friendship >= 40 }

    // MARK: Romance

    enum DateAction: Equatable { case ask, goOut, askPartner, none }

    func dateAction(_ c: Citizen) -> DateAction {
        switch c.romance {
        case .partner: return .none
        case .dating: return c.friendship >= 85 && c.dates >= 3 ? .askPartner : .goOut
        case .none:
            if c.yourKid == true { return .none }
            if people.contains(where: { $0.romance != .none }) { return .none }
            return .ask
        }
    }

    mutating func ask(_ id: Int) -> ActionResult {
        let today = day
        guard let c = citizen(id), dateAction(c) == .ask else { return ActionResult(ok: false, message: tr("That's not possible right now.")) }
        if c.friendship < 50 {
            return ActionResult(ok: false, message: tr("\(c.name) doesn't know you well enough yet. Become good friends first."))
        }
        if c.lastDate == day { return ActionResult(ok: false, message: tr("Give \(c.name) a little time. Try again tomorrow.")) }
        let chance = Double(c.friendship - 25) / 45
        if roll() < chance {
            change(id) { $0.romance = .dating; $0.friendship += 5; $0.lastDate = today }
            return ActionResult(ok: true, message: tr("\(c.name) blushes and says yes! You're dating now."))
        }
        change(id) { $0.lastDate = today }
        return ActionResult(ok: false, message: tr("\(c.name) smiles and says: let's stay friends a little longer. Maybe another day."))
    }

    mutating func askPartner(_ id: Int) -> ActionResult {
        guard let c = citizen(id), dateAction(c) == .askPartner else {
            return ActionResult(ok: false, message: tr("Go on more dates first."))
        }
        change(id) { $0.romance = .partner }
        return ActionResult(ok: true, message: tr("\(c.name) says yes! You're partners now. The whole town is happy for you."))
    }

    mutating func breakUp(_ id: Int) -> ActionResult {
        guard let c = citizen(id), c.romance != .none else { return ActionResult(ok: false, message: tr("You're not together.")) }
        change(id) { $0.romance = .none; $0.friendship -= 25; $0.dates = 0 }
        return ActionResult(ok: true, message: tr("You and \(c.name) went separate ways. They need some space."))
    }

    // MARK: - Research

    var research: [ResearchID] { researched ?? [] }

    func has(_ r: ResearchID) -> Bool { research.contains(r) }

    func researchCheck(_ r: ResearchID) -> String? {
        if has(r) { return tr("Already done.") }
        if finishedCount(.school) == 0 { return tr("Needs a \(info.building(.school).name).") }
        if let job = researching { return tr("Busy with \(Social.researchName(job.id, info)) for \(days(job.daysLeft)).") }
        let cost = Social.researchCost(r).coins
        if stock.coins < cost { return tr("Need \(cost - stock.coins) more \(info.coins).") }
        return nil
    }

    mutating func startResearch(_ r: ResearchID) -> ActionResult {
        if let problem = researchCheck(r) { return ActionResult(ok: false, message: problem) }
        let cost = Social.researchCost(r)
        stock.coins -= cost.coins
        let museumHelp = (finishedCount(.museum) > 0 ? 1 : 0) + (finishedCount(.library) > 0 ? 1 : 0)
        researching = ResearchJob(id: r, daysLeft: max(1, cost.days - museumHelp))
        return ActionResult(ok: true, message: tr("Started researching \(Social.researchName(r, info)). Done in \(days(researching!.daysLeft))."))
    }

    // MARK: - Trading at shops

    var tradesLeft: Int {
        let allowed = finishedCount(.market)
        return tradeDay == day ? max(0, allowed - (tradesUsed ?? 0)) : allowed
    }

    mutating func trade(_ t: Trade) -> ActionResult {
        guard finishedCount(.market) > 0 else { return ActionResult(ok: false, message: tr("Needs a \(info.building(.market).name).")) }
        guard tradesLeft > 0 else { return ActionResult(ok: false, message: tr("No trades left today. Each \(info.building(.market).name) gives one trade a day.")) }
        var deal = Social.tradeText(t, info)
        if has(.trade) && deal.get.coins > 0 { deal.get.coins = Int((Double(deal.get.coins) * 1.15).rounded()) }
        guard stock.covers(deal.give) else { return ActionResult(ok: false, message: tr("Not enough. You need \(info.describe(deal.give)).")) }
        stock = stock - deal.give + deal.get
        if tradeDay != day { tradeDay = day; tradesUsed = 0 }
        tradesUsed = (tradesUsed ?? 0) + 1
        return ActionResult(ok: true, message: tr("Traded \(info.describe(deal.give)) for \(info.describe(deal.get)). \(tradesLeft) trades left today."))
    }

    // MARK: - Festivals in the park

    var festivalReadyIn: Int {
        guard let last = lastFestival else { return 0 }
        return max(0, last + Social.festivalCooldown - day)
    }

    mutating func holdFestival() -> ActionResult {
        guard finishedCount(.park) > 0 else { return ActionResult(ok: false, message: tr("Needs a \(info.building(.park).name).")) }
        if festivalReadyIn > 0 { return ActionResult(ok: false, message: tr("Everyone is still tired from the last one. Ready in \(days(festivalReadyIn)).")) }
        guard stock.coins >= Social.festivalCost else { return ActionResult(ok: false, message: tr("A festival costs \(Social.festivalCost) \(info.coins).")) }
        stock.coins -= Social.festivalCost
        lastFestival = day
        modifiers.append(Modifier(text: tr("Festival"), happiness: 12, daysLeft: 3))
        if var list = citizens {
            for i in list.indices { list[i].friendship = min(100, list[i].friendship + 2) }
            citizens = list
        }
        return ActionResult(ok: true, message: tr("The whole town came to the festival! Music, food and dancing. Happiness up for 3 days, and everyone likes you a little more."))
    }

    // MARK: - Daily changes, called by endDay

    mutating func socialDay(into report: inout DayReport) {
        if var job = researching {
            job.daysLeft -= 1
            if job.daysLeft <= 0 {
                researched = research + [job.id]
                researching = nil
                report.lines.append(tr("Research finished: \(Social.researchName(job.id, info)). \(Social.researchAbout(job.id, info))"))
                report.finishedSomething = true
            } else {
                researching = job
            }
        }
        report.lines.append(contentsOf: updateCitizens())
        moodDay(into: &report)
        lawDay(into: &report)
        seasonDay(into: &report)
        deliveryDay(into: &report)
        extrasDay(into: &report)
        // Close friends sometimes bring a present.
        if let friend = people.filter({ $0.friendship >= 80 || $0.romance != .none }).randomElementSeeded(&self), roll() < 0.12 {
            let present = roll() < 0.5 ? Resources(coins: 30 + 10 * townLevel) : Resources(materials: 20 + 5 * townLevel)
            stock = stock + present
            report.lines.append(tr("\(friend.name) stopped by with a present: \(info.describe(present))."))
            report.goodNews = true
        }
    }
}

extension Array {
    func randomElementSeeded(_ g: inout GameState) -> Element? {
        isEmpty ? nil : self[Int(g.roll() * Double(count)) % count]
    }
}
