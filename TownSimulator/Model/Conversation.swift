import Foundation

/// What you can say to someone, and how each personality takes it.
enum Topic: String, CaseIterable, Identifiable {
    case howAreYou, aboutYou, townNeeds, joke, compliment, flirt
    var id: String { rawValue }

    var label: String {
        switch self {
        case .howAreYou: return tr("Ask how they're doing")
        case .aboutYou: return tr("Ask about them")
        case .townNeeds: return tr("Ask what the town needs")
        case .joke: return tr("Tell a joke")
        case .compliment: return tr("Give a compliment")
        case .flirt: return tr("Flirt")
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
        case .walk: return tr("Go for a walk")
        case .meal: return tr("Share a meal, 20")
        case .game: return tr("Play a guessing game")
        }
    }
}

enum Talk {
    static let mealCost = 20

    static let jokes = [
        tr("Why did the scarecrow win an award? Because he was outstanding in his field."),
        tr("What do you call a sleeping bull? A bulldozer."),
        tr("Why don't eggs tell jokes? They'd crack each other up."),
        tr("What did the ocean say to the beach? Nothing, it just waved."),
        tr("Why was the math book sad? It had too many problems."),
        tr("How does the moon cut its hair? Eclipse it."),
    ]

    static let hobbies = [tr("painting"), tr("playing guitar"), tr("gardening"), tr("cooking"), tr("running"), tr("reading mystery books"),
                          tr("collecting stamps"), tr("dancing"), tr("fishing"), tr("stargazing")]
    static let foods = [tr("pizza"), tr("spicy noodles"), tr("pancakes"), tr("soup"), tr("chocolate cake"), tr("tacos"), tr("fresh fruit"), tr("dumplings")]
    static let families = [tr("I have two little sisters who drive me crazy."), tr("My grandma taught me everything I know."),
                           tr("I'm an only child, so this town is kind of my family."), tr("My brother lives in another town. I miss him."),
                           tr("I have a cat named Biscuit. She's the boss of the house.")]
    static let secrets = [tr("I'm actually scared of the dark."), tr("I sing in the shower. Loudly."), tr("I never learned how to whistle."),
                          tr("I cry at every sad movie."), tr("I talk to my plants every morning.")]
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
        case (.cheerful, .love): return tr("Ha ha! You're the best, mayor!")
        case (.cheerful, .like): return tr("Aw, that's sweet of you.")
        case (.cheerful, .neutral): return tr("Okay! Sure thing.")
        case (.cheerful, .dislike): return tr("Oh... um, okay.")
        case (.grumpy, .love): return tr("Finally, someone who gets it.")
        case (.grumpy, .like): return tr("Hm. Not bad.")
        case (.grumpy, .neutral): return tr("If you say so.")
        case (.grumpy, .dislike): return tr("Ugh. Really? Was that supposed to be funny?")
        case (.shy, .love): return tr("Oh! Th-thank you... that means a lot.")
        case (.shy, .like): return tr("Hee... that's nice.")
        case (.shy, .neutral): return tr("Oh. Okay.")
        case (.shy, .dislike): return tr("Um... I'd rather not.")
        case (.dreamy, .love): return tr("That's beautiful. I'll remember this moment.")
        case (.dreamy, .like): return tr("Mm, I like that.")
        case (.dreamy, .neutral): return tr("Hmm? Oh, sorry, I was daydreaming.")
        case (.dreamy, .dislike): return tr("That feels a bit... heavy.")
        case (.ambitious, .love): return tr("Now we're talking business!")
        case (.ambitious, .like): return tr("Good. I appreciate that.")
        case (.ambitious, .neutral): return tr("Sure, sure. Anyway.")
        case (.ambitious, .dislike): return tr("I don't have time for that.")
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
            tr("In my free time I love \(hobby(c))."),
            tr("My favorite food? \(favoriteFood(c).prefix(1).uppercased() + favoriteFood(c).dropFirst()), easy."),
            Talk.pick(Talk.families, c.id, 5),
            tr("My dream is to see a \(info.building(dream(c)).name) in \(townName) one day."),
            tr("My favorite place in town is the \(info.building(favoritePlace(c)).name). Remember that if we ever go out!"),
            tr("Can I tell you a secret? \(Talk.pick(Talk.secrets, c.id, 6))"),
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
        guard let c = citizen(id) else { return ActionResult(ok: false, message: tr("They moved away.")) }
        if holdsGrudge(c) {
            return ActionResult(ok: false, message: tr("\(c.name): \(greeting(c)) I don't want to chat right now. Say sorry, and show me you mean it."))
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
                reply = tr("You already know all about me. \(all[(day + id) % all.count])")
            } else if known == all.count - 1 && c.friendship < 60 {
                reply = tr("There's one more thing... but I'll tell you when we're closer.")
            } else {
                reply = all[known]
                revealed = true
            }
        case .townNeeds:
            reply = townAdvice()
        case .joke:
            said = tr("You tell a joke: \(Talk.jokes[(day + id) % Talk.jokes.count]) ")
            reply = c.romance != .none && reaction != .dislike ? tr("Ha! You're such a dork. That's why I like you.") : Talk.voice(c.personality, reaction)
        case .compliment:
            let compliments = c.romance != .none
                ? [tr("You look amazing today."), tr("I'm so lucky to have you."), tr("Your smile is my favorite thing in \(townName).")]
                : [tr("You always brighten up \(townName)."), tr("You're really good at being a \(c.role)."),
                   tr("I love talking with you."), tr("You have a great laugh.")]
            said = tr("You say: \(compliments[(day + id) % compliments.count]) ")
            reply = c.romance != .none ? tr("Stop it, you're making me blush! ...Okay, don't stop.") : Talk.voice(c.personality, reaction)
        case .flirt:
            said = tr("You say: I always look forward to seeing you. ")
            if c.romance != .none {
                said = tr("You say: I can't stop thinking about you. ")
                reply = c.romance == .partner ? tr("Good. Because you're stuck with me. I love you.") : tr("Me neither. Honestly, it's a little distracting.")
            } else {
                reply = reaction == .dislike ? tr("Ha... let's just be friends for now.") : tr("Oh! Well... I don't mind hearing that.")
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
            if reaction == .love { message += tr(" They loved that.") }
            if reaction == .dislike { message += tr(" That didn't go over well.") }
            if let now = citizen(id), Social.friendshipWord(now) != before {
                message += tr(" You and \(c.name) are now: \(Social.friendshipWord(now)).")
            }
        } else if revealed {
            change(id) { $0.factsKnown = ($0.factsKnown ?? 0) + 1 }
        }
        // Making someone's dream come true is a big deal, once.
        if let now = citizen(id), dreamCameTrue(now), now.dreamThanked != true, (now.factsKnown ?? 0) >= 4 {
            change(id) { $0.friendship += 20; $0.dreamThanked = true }
            message += tr(" \(c.name) grabs your hands: You built the \(info.building(dream(c)).name)! My dream came true. Thank you!")
        }
        return ActionResult(ok: true, message: message)
    }

    /// What a resident thinks the town needs most right now.
    func townAdvice() -> String {
        let e = economy()
        if e.net.food < 0 { return tr("Honestly? \(info.food.prefix(1).uppercased() + info.food.dropFirst()). We eat more than we make. Another \(info.building(.foodMaker).name) would fix that.") }
        if e.energyShort { return tr("Power. Everything is running slow. Build a \(info.building(.energyMaker).name).") }
        if population >= e.housing { return tr("Homes! People want to move here but there's no room.") }
        if e.unemployed > max(2, population / 4) { return tr("Jobs. Lots of people are looking for work.") }
        if buildings.count >= landLimit { return tr("Space. The town is packed. Buying land would help.") }
        if happiness < 55 { return tr("Something fun. A festival, or a \(info.building(.park).name), would cheer people up.") }
        if finishedCount(.school) > 0 && researching == nil && research.count < ResearchID.allCases.count {
            return tr("The \(info.building(.school).name) is sitting idle. Start a research project!")
        }
        if e.net.materials < 5 { return tr("More \(info.materials). Building gets slow without it.") }
        return tr("Things are going great, mayor. Maybe save up for something big?")
    }

    // MARK: - Hanging out

    func hungOutToday(_ c: Citizen) -> Bool { c.lastHangout == day }

    /// For the guessing game, `guess` is a number from 1 to 5.
    mutating func hangOut(_ id: Int, _ activity: Activity, guess: Int = 0) -> ActionResult {
        guard let c = citizen(id) else { return ActionResult(ok: false, message: tr("They moved away.")) }
        let today = day
        if c.lastHangout == today { return ActionResult(ok: false, message: tr("You already spent time with \(c.name) today. See them tomorrow!")) }
        if activity == .meal {
            guard stock.coins >= Talk.mealCost else { return ActionResult(ok: false, message: tr("A meal costs \(Talk.mealCost) \(info.coins).")) }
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
        case .walk: story = tr("You and \(c.name) took a long walk around \(townName).")
        case .meal: story = tr("You and \(c.name) shared some \(favoriteFood(c)). Their favorite!")
        case .game: story = wonGame ? tr("You guessed \(c.name)'s number! They laugh and say you're too good at this.") : tr("\(c.name) was thinking of \(secret), not \(guess). They win this round and are very proud of it.")
        }
        return ActionResult(ok: true, message: "\(story) \(c.name): \(Talk.voice(c.personality, reaction))")
    }

    // MARK: - Dates

    func datePlaces() -> [BuildingKind] {
        Talk.datePlaces.filter { finishedCount($0) > 0 }
    }

    mutating func goOnDate(_ id: Int, at place: BuildingKind?) -> ActionResult {
        guard let c = citizen(id), c.romance == .dating else { return ActionResult(ok: false, message: tr("You're not dating.")) }
        let today = day
        if c.lastDate == today { return ActionResult(ok: false, message: tr("You already went out today.")) }
        guard stock.coins >= Social.dateCost else { return ActionResult(ok: false, message: tr("A date costs \(Social.dateCost) \(info.coins).")) }
        stock.coins -= Social.dateCost
        let favorite = place != nil && place == favoritePlace(c)
        change(id) { $0.friendship += favorite ? 14 : 8; $0.dates += 1; $0.lastDate = today }
        let where_ = place.map { tr("the \(info.building($0).name)") } ?? tr("a quiet spot in town")
        var message = tr("You and \(c.name) spent the evening at \(where_).")
        message += favorite ? tr(" It's their favorite place! They can't stop smiling.") : tr(" It was lovely.")
        if let now = citizen(id), dateAction(now) == .askPartner { message += tr(" \(c.name) seems ready for something serious.") }
        return ActionResult(ok: true, message: message)
    }
}
