import Foundation

/// The mayor's own house: upgrade it, fill its rooms, and invite people over.
struct MayorHome: Codable, Equatable {
    var level = 1
    /// Ids of the things you bought.
    var owned: [String] = []
    var lastVisit: Int?
    var visits = 0
}

enum HomeRoom: String, CaseIterable, Codable {
    case livingRoom, kitchen, bedroom, garden, kidsRoom, office

    var name: String {
        switch self {
        case .livingRoom: return tr("Living room")
        case .kitchen: return tr("Kitchen")
        case .bedroom: return tr("Bedroom")
        case .garden: return tr("Garden")
        case .kidsRoom: return tr("Kids' room")
        case .office: return tr("Home office")
        }
    }

    /// The house level that adds this room.
    var unlockLevel: Int {
        switch self {
        case .livingRoom, .kitchen, .bedroom: return 1
        case .garden: return 2
        case .kidsRoom: return 3
        case .office: return 4
        }
    }
}

struct HomeItem: Identifiable {
    var id: String
    var room: HomeRoom
    var name: String
    var cost: Resources
    var cozy: Int
    /// What a visitor says when they notice it.
    var compliment: String
}

enum Home {
    static let maxLevel = 5

    static func levelName(_ level: Int, _ theme: ThemeID) -> String {
        let names: [String]
        switch theme {
        case .farm: names = [tr("little farmhouse"), tr("cozy farmhouse"), tr("big farmhouse"), tr("country manor"), tr("grand country estate")]
        case .space: names = [tr("tiny habitat pod"), tr("family pod"), tr("double-deck habitat"), tr("sky villa"), tr("orbital mansion")]
        case .city: names = [tr("small apartment"), tr("townhouse"), tr("big townhouse"), tr("penthouse"), tr("skyline mansion")]
        case .ocean: names = [tr("little reef hut"), tr("coral cottage"), tr("big coral house"), tr("pearl villa"), tr("palace under the waves")]
        case .haunted: names = [tr("creaky cottage"), tr("crooked house"), tr("tall gabled house"), tr("moonlit manor"), tr("grand haunted mansion")]
        }
        return names[min(max(level, 1), names.count) - 1]
    }

    static func upgradeCost(toLevel level: Int) -> Resources {
        Resources(coins: 150 * (level - 1) + 50, materials: 60 * (level - 1))
    }

    static let common: [HomeItem] = [
        HomeItem(id: "sofa", room: .livingRoom, name: tr("Comfy sofa"), cost: Resources(coins: 40), cozy: 3, compliment: tr("This sofa is so comfy I might never leave.")),
        HomeItem(id: "fireplace", room: .livingRoom, name: tr("Fireplace"), cost: Resources(coins: 120, materials: 40), cozy: 6, compliment: tr("I love the fireplace! It's so warm in here.")),
        HomeItem(id: "bookshelf", room: .livingRoom, name: tr("Bookshelf"), cost: Resources(coins: 60, materials: 15), cozy: 3, compliment: tr("Look at all these books! Can I borrow one?")),
        HomeItem(id: "rug", room: .livingRoom, name: tr("Big soft rug"), cost: Resources(coins: 30), cozy: 2, compliment: tr("Your rug is so soft, I took my shoes off.")),
        HomeItem(id: "table", room: .kitchen, name: tr("Big dining table"), cost: Resources(coins: 50, materials: 15), cozy: 3, compliment: tr("What a table! You could feed the whole council here.")),
        HomeItem(id: "oven", room: .kitchen, name: tr("Big oven"), cost: Resources(coins: 90, materials: 20), cozy: 4, compliment: tr("Something smells amazing. Is that the oven?")),
        HomeItem(id: "fruit", room: .kitchen, name: tr("Fruit bowl"), cost: Resources(coins: 15), cozy: 1, compliment: tr("Ooh, can I have something from the fruit bowl?")),
        HomeItem(id: "plates", room: .kitchen, name: tr("Fancy plates"), cost: Resources(coins: 40), cozy: 2, compliment: tr("Fancy plates! You really are the mayor.")),
        HomeItem(id: "bed", room: .bedroom, name: tr("Big soft bed"), cost: Resources(coins: 80, materials: 20), cozy: 5, compliment: tr("I peeked in the bedroom. That bed looks like a cloud.")),
        HomeItem(id: "lamp", room: .bedroom, name: tr("Reading lamp"), cost: Resources(coins: 20), cozy: 1, compliment: tr("Nice reading lamp. Do you read before bed?")),
        HomeItem(id: "wardrobe", room: .bedroom, name: tr("Wardrobe"), cost: Resources(coins: 60, materials: 20), cozy: 3, compliment: tr("That wardrobe is huge. How many outfits does a mayor need?")),
        HomeItem(id: "curtains", room: .bedroom, name: tr("Blackout curtains"), cost: Resources(coins: 25), cozy: 2, compliment: tr("Those curtains look perfect for sleeping in.")),
        HomeItem(id: "flowers", room: .garden, name: tr("Flower beds"), cost: Resources(coins: 30), cozy: 3, compliment: tr("Your flowers are the prettiest in town!")),
        HomeItem(id: "swing", room: .garden, name: tr("Garden swing"), cost: Resources(coins: 50, materials: 15), cozy: 4, compliment: tr("Can I sit on the swing for a bit? Just a minute.")),
        HomeItem(id: "veggies", room: .garden, name: tr("Vegetable patch"), cost: Resources(coins: 40, materials: 10), cozy: 3, compliment: tr("You grow your own vegetables? Impressive, Mayor.")),
        HomeItem(id: "firepit", room: .garden, name: tr("Fire pit"), cost: Resources(coins: 70, materials: 20), cozy: 4, compliment: tr("We should all sit around the fire pit one night.")),
        HomeItem(id: "bunks", room: .kidsRoom, name: tr("Bunk beds"), cost: Resources(coins: 70, materials: 20), cozy: 4, compliment: tr("Bunk beds! I always wanted bunk beds.")),
        HomeItem(id: "toys", room: .kidsRoom, name: tr("Toy chest"), cost: Resources(coins: 40), cozy: 3, compliment: tr("I tripped on a toy. Don't worry, it's a happy kind of mess.")),
        HomeItem(id: "stars", room: .kidsRoom, name: tr("Glow-in-the-dark stars"), cost: Resources(coins: 20), cozy: 2, compliment: tr("The stars on the ceiling are adorable.")),
        HomeItem(id: "fort", room: .kidsRoom, name: tr("Blanket fort kit"), cost: Resources(coins: 25), cozy: 3, compliment: tr("Is that a blanket fort? Can I go in?")),
        HomeItem(id: "desk", room: .office, name: tr("Big desk"), cost: Resources(coins: 90, materials: 30), cozy: 4, compliment: tr("So this is where the big decisions happen.")),
        HomeItem(id: "map", room: .office, name: tr("Town map on the wall"), cost: Resources(coins: 40), cozy: 2, compliment: tr("Ha, my house is on your map!")),
        HomeItem(id: "chair", room: .office, name: tr("Comfy office chair"), cost: Resources(coins: 60), cozy: 3, compliment: tr("That chair spins! Can I try?")),
        HomeItem(id: "portrait", room: .office, name: tr("Mayor's portrait"), cost: Resources(coins: 100), cozy: 4, compliment: tr("Nice portrait. It really captures your... mayor-ness.")),
    ]

    static func special(_ theme: ThemeID) -> [HomeItem] {
        switch theme {
        case .farm: return [
            HomeItem(id: "quilt", room: .bedroom, name: tr("Patchwork quilt"), cost: Resources(coins: 45), cozy: 4, compliment: tr("That patchwork quilt looks like grandma made it.")),
            HomeItem(id: "rocker", room: .garden, name: tr("Porch rocking chair"), cost: Resources(coins: 55, materials: 15), cozy: 5, compliment: tr("A porch rocking chair. Now that's the good life.")),
            HomeItem(id: "jam", room: .kitchen, name: tr("Shelf of homemade jam"), cost: Resources(coins: 35), cozy: 3, compliment: tr("Is that strawberry jam? Homemade?")),
        ]
        case .space: return [
            HomeItem(id: "starwindow", room: .livingRoom, name: tr("Window to the stars"), cost: Resources(coins: 150, materials: 40), cozy: 6, compliment: tr("I could look out of this star window all day.")),
            HomeItem(id: "hammock", room: .bedroom, name: tr("Zero-gravity hammock"), cost: Resources(coins: 70), cozy: 4, compliment: tr("Does the hammock really float? That's amazing.")),
            HomeItem(id: "herbs", room: .kitchen, name: tr("Hydroponic herb wall"), cost: Resources(coins: 60, materials: 15), cozy: 3, compliment: tr("Fresh herbs, in space! Smells like Earth in here.")),
        ]
        case .city: return [
            HomeItem(id: "skyline", room: .livingRoom, name: tr("Skyline painting"), cost: Resources(coins: 80), cozy: 3, compliment: tr("That skyline painting is gorgeous. Is that our street?")),
            HomeItem(id: "espresso", room: .kitchen, name: tr("Espresso machine"), cost: Resources(coins: 90), cozy: 4, compliment: tr("Is that a real espresso machine? Make me one!")),
            HomeItem(id: "lights", room: .garden, name: tr("Rooftop string lights"), cost: Resources(coins: 40), cozy: 4, compliment: tr("The string lights make it feel like a party up here.")),
        ]
        case .ocean: return [
            HomeItem(id: "fishtank", room: .livingRoom, name: tr("Fish-tank wall"), cost: Resources(coins: 120, materials: 30), cozy: 5, compliment: tr("A fish tank... underwater. I love how silly that is.")),
            HomeItem(id: "chimes", room: .garden, name: tr("Shell wind chimes"), cost: Resources(coins: 30), cozy: 3, compliment: tr("Your shell chimes sound so peaceful in the current.")),
            HomeItem(id: "porthole", room: .bedroom, name: tr("Porthole bed"), cost: Resources(coins: 90, materials: 25), cozy: 5, compliment: tr("You sleep next to a porthole? Watching fish go by? Dreamy.")),
        ]
        case .haunted: return [
            HomeItem(id: "ghostportrait", room: .livingRoom, name: tr("Friendly ghost portrait"), cost: Resources(coins: 70), cozy: 4, compliment: tr("I think your ghost portrait just winked at me.")),
            HomeItem(id: "cauldron", room: .kitchen, name: tr("Bubbling cauldron"), cost: Resources(coins: 80, materials: 20), cozy: 4, compliment: tr("What's in the cauldron? Smells like pumpkin soup.")),
            HomeItem(id: "pumpkins", room: .garden, name: tr("Pumpkin patch"), cost: Resources(coins: 35), cozy: 4, compliment: tr("Your pumpkin patch is the best in Hollow Hill!")),
        ]
        }
    }

    static func items(_ theme: ThemeID) -> [HomeItem] { common + special(theme) }
}

extension GameState {
    var house: MayorHome { home ?? MayorHome() }

    var houseName: String { Home.levelName(house.level, theme) }

    func homeItems(in room: HomeRoom) -> [HomeItem] { Home.items(theme).filter { $0.room == room } }

    func owns(_ item: HomeItem) -> Bool { house.owned.contains(item.id) }

    func roomOpen(_ room: HomeRoom) -> Bool { house.level >= room.unlockLevel }

    /// How cozy the house is: everything you bought, plus a bit for each house level.
    var coziness: Int {
        let items = Home.items(theme).filter { house.owned.contains($0.id) }
        return items.reduce(0) { $0 + $1.cozy } + 5 * (house.level - 1)
    }

    var cozinessWord: String {
        switch coziness {
        case ..<10: return tr("bare")
        case ..<25: return tr("homey")
        case ..<45: return tr("cozy")
        case ..<70: return tr("lovely")
        default: return tr("a dream home")
        }
    }

    mutating func upgradeHouse() -> ActionResult {
        guard house.level < Home.maxLevel else { return ActionResult(ok: false, message: tr("Your house can't get any bigger. It's already a \(houseName)!")) }
        let cost = Home.upgradeCost(toLevel: house.level + 1)
        guard stock.covers(cost) else { return ActionResult(ok: false, message: tr("Moving up costs \(info.describe(cost)). You need \(info.describe(stock.shortfall(for: cost))) more.")) }
        stock = stock - cost
        var h = house
        h.level += 1
        home = h
        let newRoom = HomeRoom.allCases.first { $0.unlockLevel == h.level }
        let room = newRoom.map { tr(" You got a new room: the \($0.name.lowercased())!") } ?? tr(" Everything feels grand.")
        let who = partner.map { tr(" \($0.name) runs from room to room, laughing.") } ?? ""
        return ActionResult(ok: true, message: tr("You moved up to a \(houseName).\(room)\(who)"))
    }

    mutating func buyHomeItem(_ id: String) -> ActionResult {
        guard let item = Home.items(theme).first(where: { $0.id == id }) else { return ActionResult(ok: false, message: tr("That's not for sale.")) }
        guard roomOpen(item.room) else { return ActionResult(ok: false, message: tr("You need a bigger house for a \(item.room.name.lowercased()).")) }
        guard !owns(item) else { return ActionResult(ok: false, message: tr("You already have the \(item.name.lowercased()).")) }
        guard stock.covers(item.cost) else { return ActionResult(ok: false, message: tr("The \(item.name.lowercased()) costs \(info.describe(item.cost)). You need \(info.describe(stock.shortfall(for: item.cost))) more.")) }
        stock = stock - item.cost
        var h = house
        h.owned.append(item.id)
        home = h
        var line = tr("You put a \(item.name.lowercased()) in the \(item.room.name.lowercased()). Your home is \(cozinessWord) now.")
        if let p = partner, roll() < 0.5 {
            switch p.personality {
            case .cheerful: line += tr(" \(p.name): \"I love it!\"")
            case .grumpy: line += tr(" \(p.name): \"...Fine. It's nice. Happy?\"")
            case .shy: line += tr(" \(p.name) smiles and quietly moves it a little to the left.")
            case .dreamy: line += tr(" \(p.name): \"It feels more like us now.\"")
            case .ambitious: line += tr(" \(p.name): \"Next we need a bigger one.\"")
            }
        }
        return ActionResult(ok: true, message: line)
    }

    /// Who you can invite: anyone in town except your partner, who already lives here.
    var guestsYouCanInvite: [Citizen] { people.filter { $0.romance != .partner } }

    func inviteCheck() -> String? {
        if house.lastVisit == day { return tr("You already had someone over today.") }
        if guestsYouCanInvite.isEmpty { return tr("There's nobody to invite yet.") }
        return nil
    }

    mutating func inviteOver(_ id: Int) -> ActionResult {
        if let problem = inviteCheck() { return ActionResult(ok: false, message: problem) }
        guard let c = citizen(id), c.romance != .partner else { return ActionResult(ok: false, message: tr("They can't come right now.")) }
        let gain = 4 + coziness / 15
        let today = day
        change(id) { $0.friendship = min(100, $0.friendship + gain); $0.lastHangout = today }
        var h = house
        h.lastVisit = today
        h.visits += 1
        home = h
        let mine = Home.items(theme).filter { owns($0) }
        let remark = mine.isEmpty ? tr("It's... very minimal in here, Mayor. Very... clean.") : mine[Int(roll() * Double(mine.count)) % mine.count].compliment
        var line = tr("\(c.name) came over to your \(houseName). \"\(remark)\"")
        if let p = partner { line += tr(" \(p.name) makes everyone tea.") }
        if let pet { line += tr(" \(pet.name) won't leave \(c.name) alone.") }
        line += tr(" You're closer now.")
        return ActionResult(ok: true, message: line)
    }

    /// The house's small daily effects, called at the end of each day.
    mutating func homeDay(into report: inout DayReport) {
        let cozy = coziness
        if cozy >= 20, let p = partner { change(p.id) { $0.friendship = min(100, $0.friendship + 1) } }
        if cozy >= 30 && homeItems(in: .kidsRoom).contains(where: owns) {
            for k in kids { changeKid(k.id) { $0.bond = min(100, $0.bond + 1) } }
        }
        if cozy >= 25, var p = pet { p.love = min(100, p.love + 1); pet = p }
        if cozy >= 60 { grant(.dreamHome) }
    }
}
