import Foundation

// MARK: - Your pet

struct Pet: Codable, Equatable {
    var kind: Int
    var name: String
    var adopted: Int
    var love = 50
    var lastPet = 0
    var lastFed: Int
    var lastWalk = 0
    var lastTrick = 0
    var tricks = 0
}

enum Pets {
    static let adoptCost = 40
    static let foodPerMeal = 2
    static let tricks = ["sit", "shake paws", "roll over", "play dead", "dance on their back legs"]
    static let names = ["Biscuit", "Pickles", "Nova", "Mochi", "Ziggy", "Pepper", "Comet", "Waffles"]

    static func kinds(_ theme: ThemeID) -> [String] {
        switch theme {
        case .farm: return ["sheepdog", "barn cat"]
        case .space: return ["robot dog", "moon cat"]
        case .city: return ["dog", "cat"]
        case .ocean: return ["seal pup", "sea turtle"]
        case .haunted: return ["black cat", "ghost dog"]
        }
    }
}

extension GameState {
    func petKind(_ p: Pet) -> String { Pets.kinds(theme)[p.kind % 2] }

    func describe(_ p: Pet) -> String {
        var s = "\(p.name), your \(petKind(p)). "
        switch p.love {
        case 90...: s += "Thinks you're the best person in the whole world."
        case 60...: s += "Loves you."
        case 35...: s += "Likes you."
        default: s += "Feels ignored."
        }
        if day - p.lastFed >= 1 { s += " Hungry!" }
        if p.tricks > 0 { s += " Knows \(p.tricks) \(p.tricks == 1 ? "trick" : "tricks")." }
        return s
    }

    mutating func changePet(_ body: (inout Pet) -> Void) {
        guard var p = pet else { return }
        body(&p)
        p.love = min(100, max(0, p.love))
        pet = p
        if p.love >= 100 { grant(.bestBuddy) }
        if p.tricks >= Pets.tricks.count { grant(.trickMaster) }
    }

    mutating func adoptPet(kind: Int, name: String) -> ActionResult {
        if pet != nil { return ActionResult(ok: false, message: "You already have a pet.") }
        guard stock.coins >= Pets.adoptCost else { return ActionResult(ok: false, message: "Adopting costs \(Pets.adoptCost) \(info.coins).") }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? Pets.names[(day + kind) % Pets.names.count] : String(trimmed.prefix(20))
        stock.coins -= Pets.adoptCost
        pet = Pet(kind: kind, name: finalName, adopted: day, lastFed: day - 1)
        let p = pet!
        return ActionResult(ok: true, message: "Welcome home, \(finalName)! Your new \(petKind(p)) follows you everywhere now, even into buildings. They're hungry, so feed them first. Then every day.")
    }

    mutating func petThePet() -> ActionResult {
        let today = day
        guard let p = pet else { return ActionResult(ok: false, message: "You don't have a pet.") }
        if p.lastPet == day { return ActionResult(ok: true, message: "\(p.name) leans into your hand. They'd let you do this all day.") }
        changePet { $0.love += 3; $0.lastPet = today }
        let lines = p.kind == 0
            ? ["\(p.name) flops over for belly rubs.", "\(p.name)'s tail wags so hard their whole body wiggles.", "\(p.name) licks your face. Thanks, \(p.name)."]
            : ["\(p.name) purrs like a tiny engine.", "\(p.name) headbutts your hand for more.", "\(p.name) pretends not to care, then climbs into your lap."]
        return ActionResult(ok: true, message: lines[(day + p.lastFed) % lines.count])
    }

    mutating func feedPet() -> ActionResult {
        let today = day
        guard let p = pet else { return ActionResult(ok: false, message: "You don't have a pet.") }
        if p.lastFed == day { return ActionResult(ok: false, message: "\(p.name) already ate today. They'd eat again, though. They always would.") }
        guard stock.food >= Pets.foodPerMeal else { return ActionResult(ok: false, message: "Need \(Pets.foodPerMeal) \(info.food).") }
        stock.food -= Pets.foodPerMeal
        changePet { $0.love += 4; $0.lastFed = today }
        return ActionResult(ok: true, message: "\(p.name) eats everything in about four seconds, then looks at you like they've never been fed in their life.")
    }

    mutating func walkPet() -> ActionResult {
        let today = day
        guard let p = pet else { return ActionResult(ok: false, message: "You don't have a pet.") }
        if p.lastWalk == day { return ActionResult(ok: false, message: "You already went for a walk today. \(p.name) is napping.") }
        changePet { $0.love += 6; $0.lastWalk = today }
        var line = "You take \(p.name) for a walk around \(townName)."
        if let c = people.randomElementSeeded(&self) {
            change(c.id) { $0.friendship += 2 }
            line += " You bump into \(c.name). " + petReaction(c, p)
        }
        return ActionResult(ok: true, message: line)
    }

    mutating func teachTrick() -> ActionResult {
        let today = day
        guard let p = pet else { return ActionResult(ok: false, message: "You don't have a pet.") }
        if p.tricks >= Pets.tricks.count { return ActionResult(ok: false, message: "\(p.name) knows every trick! Show-off.") }
        if p.lastTrick == day { return ActionResult(ok: false, message: "\(p.name) is tired of practicing. Try tomorrow.") }
        if p.love < 40 { return ActionResult(ok: false, message: "\(p.name) won't listen yet. Spend more time together first.") }
        let trick = Pets.tricks[p.tricks]
        let learned = roll() < 0.5 + Double(p.love) / 200
        changePet { $0.lastTrick = today; if learned { $0.tricks += 1; $0.love += 2 } }
        return ActionResult(ok: learned, message: learned
            ? "\(p.name) learned to \(trick)! You give them a treat and a lot of praise."
            : "You practice \"\(trick)\" over and over. \(p.name) mostly sits there looking cute. Try again tomorrow.")
    }

    /// What someone says when they meet your pet.
    func petReaction(_ c: Citizen, _ p: Pet) -> String {
        switch c.personality {
        case .cheerful: return "\(c.name): \"\(p.name)! Who's the best \(petKind(p))? You are!\""
        case .grumpy: return "\(c.name): \"Hmph. Keep that \(petKind(p)) away from my shoes.\" They secretly pat \(p.name) on the head."
        case .shy: return "\(c.name) kneels down and \(p.name) gently sniffs their hand. They both look happy."
        case .dreamy: return "\(c.name): \"I think \(p.name) was a king in another life.\""
        case .ambitious: return "\(c.name): \"\(p.name) should be on the town posters. Think about it.\""
        }
    }

    /// Your pet tags along inside buildings.
    func petInside(_ b: Building) -> String? {
        guard let p = pet else { return nil }
        let visitor = people.first { $0.workplace == b.id }
        var s = "\(p.name) trots in behind you and sniffs around."
        if let v = visitor { s += " " + petReaction(v, p) }
        return s
    }

    mutating func petDay(into report: inout DayReport) {
        guard let p = pet else { return }
        let tomorrow = day + 1
        if tomorrow - p.lastFed >= 2 {
            changePet { $0.love -= 6 }
            report.lines.append("\(p.name) is really hungry! Feed them on the Home tab.")
        } else if tomorrow - max(p.lastPet, p.lastWalk) >= 4 {
            changePet { $0.love -= 2 }
        }
    }
}
