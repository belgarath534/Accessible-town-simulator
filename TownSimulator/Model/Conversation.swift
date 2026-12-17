import Foundation

/// What you can say to someone, and how each personality takes it.
enum Topic: String, CaseIterable, Identifiable {
    case howAreYou, aboutYou, townNeeds, joke, compliment, flirt
    var id: String { rawValue }

    var label: String {
        switch self {
        case .howAreYou: return "Ask how they're doing"
        case .aboutYou: return "Ask about them"
        case .townNeeds: return "Ask what the town needs"
        case .joke: return "Tell a joke"
        case .compliment: return "Give a compliment"
        case .flirt: return "Flirt"
        }
    }
}

enum Reaction: Int {
    case dislike = -2, neutral = 2, like = 5, love = 8
}

enum Activity: String, CaseIterable, Identifiable {
    case walk, meal, game
    var id: String { rawValue }

    var label: String {
        switch self {
        case .walk: return "Go for a walk"
        case .meal: return "Share a meal, 20"
        case .game: return "Play a guessing game"
        }
    }
}

enum Talk {
    static let mealCost = 20

    static let jokes = [
        "Why did the scarecrow win an award? Because he was outstanding in his field.",
        "What do you call a sleeping bull? A bulldozer.",
        "Why don't eggs tell jokes? They'd crack each other up.",
        "What did the ocean say to the beach? Nothing, it just waved.",
        "Why was the math book sad? It had too many problems.",
        "How does the moon cut its hair? Eclipse it.",
    ]

    static let hobbies = ["painting", "playing guitar", "gardening", "cooking", "running", "reading mystery books",
                          "collecting stamps", "dancing", "fishing", "stargazing"]
    static let foods = ["pizza", "spicy noodles", "pancakes", "soup", "chocolate cake", "tacos", "fresh fruit", "dumplings"]
    static let families = ["I have two little sisters who drive me crazy.", "My grandma taught me everything I know.",
                           "I'm an only child, so this town is kind of my family.", "My brother lives in another town. I miss him.",
                           "I have a cat named Biscuit. She's the boss of the house."]
    static let secrets = ["I'm actually scared of the dark.", "I sing in the shower. Loudly.", "I never learned how to whistle.",
                          "I cry at every sad movie.", "I talk to my plants every morning."]
    static let dreamKinds: [BuildingKind] = [.park, .museum, .restaurant, .stadium, .school, .clinic, .market, .library, .theater, .hotel]
    static let datePlaces: [BuildingKind] = [.park, .restaurant, .museum, .stadium, .market, .theater, .library]

    static func pick<T>(_ list: [T], _ id: Int, _ salt: Int) -> T {
        list[Int((UInt64(id) &* 2_654_435_761 &+ UInt64(salt) &* 40503) % UInt64(list.count))]
    }

    static func reaction(_ p: Personality, _ t: Topic, friendship: Int) -> Reaction {
        switch (p, t) {
        case (.cheerful, .joke): return .love
        case (.cheerful, .townNeeds): return .neutral
        case (.cheerful, _): return .like
        case (.grumpy, .joke): return .dislike
        case (.grumpy, .townNeeds): return .love
        case (.grumpy, .aboutYou): return .like
        case (.grumpy, .flirt): return friendship >= 60 ? .like : .dislike
        case (.grumpy, _): return .neutral
        case (.shy, .compliment): return .love
        case (.shy, .aboutYou): return friendship >= 30 ? .like : .neutral
        case (.shy, .joke), (.shy, .howAreYou): return .like
        case (.shy, _): return .neutral
        case (.dreamy, .aboutYou), (.dreamy, .flirt): return .love
        case (.dreamy, .townNeeds): return .neutral
        case (.dreamy, .joke): return .neutral
        case (.dreamy, _): return .like
        case (.ambitious, .townNeeds): return .love
        case (.ambitious, .aboutYou), (.ambitious, .compliment): return .like
        case (.ambitious, _): return .neutral
        }
    }

    static func reaction(_ p: Personality, _ a: Activity) -> Reaction {
        switch (p, a) {
        case (.cheerful, .game), (.grumpy, .meal), (.shy, .walk), (.dreamy, .walk), (.ambitious, .game): return .love
        case (.ambitious, .walk), (.dreamy, .meal), (.shy, .game): return .neutral
        default: return .like
        }
    }

    static func voice(_ p: Personality, _ r: Reaction) -> String {
        switch (p, r) {
        case (.cheerful, .love): return "Ha ha! You're the best, mayor!"
        case (.cheerful, .like): return "Aw, that's sweet of you."
        case (.cheerful, .neutral): return "Okay! Sure thing."
        case (.cheerful, .dislike): return "Oh... um, okay."
        case (.grumpy, .love): return "Finally, someone who gets it."
        case (.grumpy, .like): return "Hm. Not bad."
        case (.grumpy, .neutral): return "If you say so."
        case (.grumpy, .dislike): return "Ugh. Really? Was that supposed to be funny?"
        case (.shy, .love): return "Oh! Th-thank you... that means a lot."
        case (.shy, .like): return "Hee... that's nice."
        case (.shy, .neutral): return "Oh. Okay."
        case (.shy, .dislike): return "Um... I'd rather not."
        case (.dreamy, .love): return "That's beautiful. I'll remember this moment."
        case (.dreamy, .like): return "Mm, I like that."
        case (.dreamy, .neutral): return "Hmm? Oh, sorry, I was daydreaming."
        case (.dreamy, .dislike): return "That feels a bit... heavy."
        case (.ambitious, .love): return "Now we're talking business!"
        case (.ambitious, .like): return "Good. I appreciate that."
        case (.ambitious, .neutral): return "Sure, sure. Anyway."
        case (.ambitious, .dislike): return "I don't have time for that."
        }
    }
}

extension GameState {
    // MARK: - Who they are

    func hobby(_ c: Citizen) -> String { Talk.pick(Talk.hobbies, c.id, 1) }
    func favoriteFood(_ c: Citizen) -> String { Talk.pick(Talk.foods, c.id, 2) }
    func dream(_ c: Citizen) -> BuildingKind { Talk.pick(Talk.dreamKinds, c.id, 3) }
    func favoritePlace(_ c: Citizen) -> BuildingKind { Talk.pick(Talk.datePlaces, c.id, 4) }

    /// Things they tell you about themselves, one at a time. The secret waits until you are close.
    func facts(_ c: Citizen) -> [String] {
        [
            "In my free time I love \(hobby(c)).",
            "My favorite food? \(favoriteFood(c).prefix(1).uppercased() + favoriteFood(c).dropFirst()), easy.",
            Talk.pick(Talk.families, c.id, 5),
            "My dream is to see a \(info.building(dream(c)).name) in \(townName) one day.",
            "My favorite place in town is the \(info.building(favoritePlace(c)).name). Remember that if we ever go out!",
            "Can I tell you a secret? \(Talk.pick(Talk.secrets, c.id, 6))",
        ]
    }

    func knownFacts(_ c: Citizen) -> [String] { Array(facts(c).prefix(c.factsKnown ?? 0)) }

    func dreamCameTrue(_ c: Citizen) -> Bool { finishedCount(dream(c)) > 0 }

    // MARK: - Talking

    func topics(for c: Citizen) -> [Topic] {
        Topic.allCases.filter { $0 != .flirt || (c.yourKid != true && (c.romance != .none || c.friendship >= 40)) }
    }

    func talkedToday(_ c: Citizen) -> Bool { c.lastTalk == day }

    /// Say something. The first thing you say each day changes your friendship; later ones are just chatting.
    mutating func converse(_ id: Int, _ topic: Topic) -> ActionResult {
        guard let c = citizen(id) else { return ActionResult(ok: false, message: "They moved away.") }
        if holdsGrudge(c) {
            return ActionResult(ok: false, message: "\(c.name): \(greeting(c)) I don't want to chat right now. Say sorry, and show me you mean it.")
        }
        let today = day
        let reaction = Talk.reaction(c.personality, topic, friendship: c.friendship)
        var said = ""
        var reply = ""
        var revealed = false

        switch topic {
        case .howAreYou:
            reply = talkLine(c)
        case .aboutYou:
            let known = c.factsKnown ?? 0
            let all = facts(c)
            if known >= all.count {
                reply = "You already know all about me. \(all[(day + id) % all.count])"
            } else if known == all.count - 1 && c.friendship < 60 {
                reply = "There's one more thing... but I'll tell you when we're closer."
            } else {
                reply = all[known]
                revealed = true
            }
        case .townNeeds:
            reply = townAdvice()
        case .joke:
            said = "You tell a joke: \(Talk.jokes[(day + id) % Talk.jokes.count]) "
            reply = c.romance != .none && reaction != .dislike ? "Ha! You're such a dork. That's why I like you." : Talk.voice(c.personality, reaction)
        case .compliment:
            let compliments = c.romance != .none
                ? ["You look amazing today.", "I'm so lucky to have you.", "Your smile is my favorite thing in \(townName)."]
                : ["You always brighten up \(townName).", "You're really good at being a \(c.role).",
                   "I love talking with you.", "You have a great laugh."]
            said = "You say: \(compliments[(day + id) % compliments.count]) "
            reply = c.romance != .none ? "Stop it, you're making me blush! ...Okay, don't stop." : Talk.voice(c.personality, reaction)
        case .flirt:
            said = "You say: I always look forward to seeing you. "
            if c.romance != .none {
                said = "You say: I can't stop thinking about you. "
                reply = c.romance == .partner ? "Good. Because you're stuck with me. I love you." : "Me neither. Honestly, it's a little distracting."
            } else {
                reply = reaction == .dislike ? "Ha... let's just be friends for now." : "Oh! Well... I don't mind hearing that."
            }
        }

        var message = "\(said)\(c.name): \(reply)"
        if c.lastTalk != today {
            var gain = reaction.rawValue
            if topic == .flirt && c.romance != .none { gain = Reaction.love.rawValue }
            let before = Social.friendshipWord(c)
            change(id) {
                $0.friendship += gain
                $0.lastTalk = today
                if revealed { $0.factsKnown = ($0.factsKnown ?? 0) + 1 }
            }
            if reaction == .love { message += " They loved that." }
            if reaction == .dislike { message += " That didn't go over well." }
            if let now = citizen(id), Social.friendshipWord(now) != before {
                message += " You and \(c.name) are now: \(Social.friendshipWord(now))."
            }
        } else if revealed {
            change(id) { $0.factsKnown = ($0.factsKnown ?? 0) + 1 }
        }
        // Making someone's dream come true is a big deal, once.
        if let now = citizen(id), dreamCameTrue(now), now.dreamThanked != true, (now.factsKnown ?? 0) >= 4 {
            change(id) { $0.friendship += 20; $0.dreamThanked = true }
            message += " \(c.name) grabs your hands: You built the \(info.building(dream(c)).name)! My dream came true. Thank you!"
        }
        return ActionResult(ok: true, message: message)
    }

    /// What a resident thinks the town needs most right now.
    func townAdvice() -> String {
        let e = economy()
        if e.net.food < 0 { return "Honestly? \(info.food.prefix(1).uppercased() + info.food.dropFirst()). We eat more than we make. Another \(info.building(.foodMaker).name) would fix that." }
        if e.energyShort { return "Power. Everything is running slow. Build a \(info.building(.energyMaker).name)." }
        if population >= e.housing { return "Homes! People want to move here but there's no room." }
        if e.unemployed > max(2, population / 4) { return "Jobs. Lots of people are looking for work." }
        if buildings.count >= landLimit { return "Space. The town is packed. Buying land would help." }
        if happiness < 55 { return "Something fun. A festival, or a \(info.building(.park).name), would cheer people up." }
        if finishedCount(.school) > 0 && researching == nil && research.count < ResearchID.allCases.count {
            return "The \(info.building(.school).name) is sitting idle. Start a research project!"
        }
        if e.net.materials < 5 { return "More \(info.materials). Building gets slow without it." }
        return "Things are going great, mayor. Maybe save up for something big?"
    }

    // MARK: - Hanging out

    func hungOutToday(_ c: Citizen) -> Bool { c.lastHangout == day }

    /// For the guessing game, `guess` is a number from 1 to 5.
    mutating func hangOut(_ id: Int, _ activity: Activity, guess: Int = 0) -> ActionResult {
        guard let c = citizen(id) else { return ActionResult(ok: false, message: "They moved away.") }
        let today = day
        if c.lastHangout == today { return ActionResult(ok: false, message: "You already spent time with \(c.name) today. See them tomorrow!") }
        if activity == .meal {
            guard stock.coins >= Talk.mealCost else { return ActionResult(ok: false, message: "A meal costs \(Talk.mealCost) \(info.coins).") }
            stock.coins -= Talk.mealCost
        }
        let secret = Int(roll() * 5) % 5 + 1
        let wonGame = activity == .game && guess == secret
        let reaction = Talk.reaction(c.personality, activity)
        var gain = reaction.rawValue
        if activity == .game && wonGame { gain += 4 }
        change(id) { $0.friendship += gain; $0.lastHangout = today }
        let story: String
        switch activity {
        case .walk: story = "You and \(c.name) took a long walk around \(townName)."
        case .meal: story = "You and \(c.name) shared some \(favoriteFood(c)). Their favorite!"
        case .game: story = wonGame ? "You guessed \(c.name)'s number! They laugh and say you're too good at this." : "\(c.name) was thinking of \(secret), not \(guess). They win this round and are very proud of it."
        }
        return ActionResult(ok: true, message: "\(story) \(c.name): \(Talk.voice(c.personality, reaction))")
    }

    // MARK: - Dates

    func datePlaces() -> [BuildingKind] {
        Talk.datePlaces.filter { finishedCount($0) > 0 }
    }

    mutating func goOnDate(_ id: Int, at place: BuildingKind?) -> ActionResult {
        guard let c = citizen(id), c.romance == .dating else { return ActionResult(ok: false, message: "You're not dating.") }
        let today = day
        if c.lastDate == today { return ActionResult(ok: false, message: "You already went out today.") }
        guard stock.coins >= Social.dateCost else { return ActionResult(ok: false, message: "A date costs \(Social.dateCost) \(info.coins).") }
        stock.coins -= Social.dateCost
        let favorite = place != nil && place == favoritePlace(c)
        change(id) { $0.friendship += favorite ? 14 : 8; $0.dates += 1; $0.lastDate = today }
        let where_ = place.map { "the \(info.building($0).name)" } ?? "a quiet spot in town"
        var message = "You and \(c.name) spent the evening at \(where_)."
        message += favorite ? " It's their favorite place! They can't stop smiling." : " It was lovely."
        if let now = citizen(id), dateAction(now) == .askPartner { message += " \(c.name) seems ready for something serious." }
        return ActionResult(ok: true, message: message)
    }
}
