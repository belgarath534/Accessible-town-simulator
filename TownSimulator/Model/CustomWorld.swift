import Foundation

/// A world the player makes up: it starts from one of the five worlds
/// (for music, sounds and kinds of buildings) and renames whatever they like.
/// Anything left empty keeps the starting world's name.
struct CustomWorld: Codable, Equatable {
    var name = ""
    var people = ""
    var coins = ""
    var food = ""
    var materials = ""
    var energy = ""
    /// BuildingKind raw value to the player's name for it.
    var buildings: [String: String] = [:]
    /// VehicleKind raw value to the player's name for it.
    var vehicles: [String: String] = [:]

    static let maxLength = 30

    /// Trims every name and drops empty ones, so the starting world fills the gaps.
    func cleaned() -> CustomWorld {
        func c(_ s: String) -> String { String(s.trimmingCharacters(in: .whitespacesAndNewlines).prefix(CustomWorld.maxLength)) }
        var w = CustomWorld(name: c(name), people: c(people), coins: c(coins), food: c(food), materials: c(materials), energy: c(energy))
        w.buildings = buildings.mapValues(c).filter { !$0.value.isEmpty && BuildingKind(rawValue: $0.key) != nil }
        w.vehicles = vehicles.mapValues(c).filter { !$0.value.isEmpty && VehicleKind(rawValue: $0.key) != nil }
        return w
    }

    func apply(to base: ThemeInfo) -> ThemeInfo {
        var t = base
        func pick(_ mine: String, _ theirs: String) -> String { mine.isEmpty ? theirs : mine }
        t.name = pick(name, tr("Your own world"))
        t.tagline = tr("Your own world, made from \(base.name).")
        t.intro = tr("Welcome to \(t.name), a world all your own. \(base.intro)")
        t.people = pick(people, base.people)
        t.coins = pick(coins, base.coins)
        t.food = pick(food, base.food)
        t.materials = pick(materials, base.materials)
        t.energy = pick(energy, base.energy)
        for (key, value) in buildings {
            guard let kind = BuildingKind(rawValue: key), let old = t.buildings[kind] else { continue }
            t.buildings[kind] = NamedThing(name: value, about: old.about)
        }
        for (key, value) in vehicles {
            guard let kind = VehicleKind(rawValue: key), let old = t.vehicles[kind] else { continue }
            t.vehicles[kind] = NamedThing(name: value, about: old.about)
        }
        return t
    }
}

extension GameState {
    /// Rename things in this town's world. Empty names go back to the starting world's.
    mutating func renameWorld(_ world: CustomWorld) -> ActionResult {
        let w = world.cleaned()
        if w == CustomWorld() {
            custom = nil
            return ActionResult(ok: true, message: tr("\(townName) is back to the \(info.name) names."))
        }
        custom = w
        return ActionResult(ok: true, message: tr("Done! \(townName) now lives in \(info.name). The \(info.people) love the new names."))
    }
}
