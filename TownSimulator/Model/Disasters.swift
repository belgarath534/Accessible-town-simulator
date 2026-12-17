import Foundation

// MARK: - Disasters you play through
// Turn by turn, never against a clock, so there is always time to listen and choose.

struct Disaster: Codable, Equatable {
    enum Step: String, Codable { case respond, rescue, aftermath }

    var kind: Int
    var buildingID: Int
    var day: Int
    var step = Step.respond
    /// How well the response is going, from 0 to 1.
    var chance = 0.5
    var damaged = false
    var hurt: String?
}

enum DisasterMove: String, CaseIterable, Identifiable {
    case sendVehicle, callStation, hireHelp, everyone
    case peopleFirst, buildingFirst
    case rebuild, repairSlowly, clearAway
    var id: String { rawValue }
}

struct DisasterKind {
    var title: String
    /// Uses {b} for the building.
    var alarm: String
    var damage: String
}

enum Disasters {
    static let startDay = 8
    static let baseChance = 0.035
    static let slowRepairDays = 6

    static func kinds(_ theme: ThemeID) -> [DisasterKind] {
        switch theme {
        case .farm: return [
            DisasterKind(title: "Barn fire", alarm: "Smoke is pouring out of {b}! The hay caught fire.", damage: "{b} burned down to the beams."),
            DisasterKind(title: "Tornado", alarm: "A tornado is spinning across the fields, straight for {b}!", damage: "The tornado tore the roof off {b}."),
        ]
        case .space: return [
            DisasterKind(title: "Meteor strike", alarm: "A meteor is coming down right next to {b}!", damage: "The meteor smashed a hole in {b}."),
            DisasterKind(title: "Air leak", alarm: "Alarms are blaring! {b} is leaking air into space.", damage: "{b} lost its air and had to be sealed off."),
        ]
        case .city: return [
            DisasterKind(title: "Building fire", alarm: "Fire! Flames are coming out of the windows of {b}!", damage: "{b} is badly burned inside."),
            DisasterKind(title: "Flash flood", alarm: "A burst water main is flooding the street, and water is pouring into {b}!", damage: "{b} is flooded to the ceiling."),
        ]
        case .ocean: return [
            DisasterKind(title: "Shark attack", alarm: "A giant shark is ramming the glass of {b}! Cracks are spreading.", damage: "The shark broke through {b}, and it filled with water."),
            DisasterKind(title: "Dome crack", alarm: "Bubbles are streaming out of a crack in {b}!", damage: "{b} cracked open and flooded."),
        ]
        case .haunted: return [
            DisasterKind(title: "Ghost storm", alarm: "Angry spirits are howling around {b}, rattling every window!", damage: "The spirits turned {b} upside down. Literally."),
            DisasterKind(title: "Sinkhole", alarm: "The ground is cracking open right under {b}!", damage: "{b} sank halfway into the ground."),
        ]
        }
    }

    static func hireCost(_ level: Int) -> Int { 40 + 15 * level }
}

extension GameState {
    var activeDisaster: Disaster? {
        guard let d = disaster, buildings.contains(where: { $0.id == d.buildingID }) else { return nil }
        return d
    }

    func disasterKind(_ d: Disaster) -> DisasterKind {
        let list = Disasters.kinds(theme)
        return list[d.kind % list.count]
    }

    func disasterBuilding(_ d: Disaster) -> Building? { buildings.first { $0.id == d.buildingID } }

    func disasterText(_ text: String, _ d: Disaster) -> String {
        text.replacingOccurrences(of: "{b}", with: disasterBuilding(d).map { name(of: $0) } ?? "the building")
    }

    /// What's happening and what to decide, read out at the top of the emergency screen.
    func disasterStatus(_ d: Disaster) -> String {
        let k = disasterKind(d)
        switch d.step {
        case .respond: return "\(k.title)! \(disasterText(k.alarm, d)) How do you respond?"
        case .rescue: return "Help is there. \(chanceWord(d.chance)) Who do you save first?"
        case .aftermath: return "\(disasterText(k.damage, d)) What now?"
        }
    }

    private func chanceWord(_ c: Double) -> String {
        switch c {
        case 0.85...: return "It's going really well."
        case 0.65...: return "It's going okay."
        default: return "It's going badly."
        }
    }

    func disasterMoves(_ d: Disaster) -> [DisasterMove] {
        switch d.step {
        case .respond: return [.sendVehicle, .callStation, .hireHelp, .everyone]
        case .rescue: return [.peopleFirst, .buildingFirst]
        case .aftermath: return [.rebuild, .repairSlowly, .clearAway]
        }
    }

    func rebuildCost(_ b: Building) -> Resources { Catalog.stats(b.kind).cost.scaled(0.5) }

    func moveLabel(_ m: DisasterMove, _ d: Disaster) -> String {
        let b = disasterBuilding(d)
        switch m {
        case .sendVehicle: return "Send the \(info.vehicle(.emergency).name)"
        case .callStation: return "Call the \(info.building(.fireStation).name) crew"
        case .hireHelp: return "Pay for outside help, \(Disasters.hireCost(townLevel)) \(info.coins)"
        case .everyone: return "Ask everyone in town to help"
        case .peopleFirst: return "Get everyone out first"
        case .buildingFirst: return "Try to save the building"
        case .rebuild: return "Rebuild it, \(b.map { info.describe(rebuildCost($0)) } ?? "")"
        case .repairSlowly: return "Repair it slowly for free, \(days(Disasters.slowRepairDays))"
        case .clearAway: return "Clear it away and move people elsewhere"
        }
    }

    /// Nil when the move can be made.
    func moveCheck(_ m: DisasterMove, _ d: Disaster) -> String? {
        switch m {
        case .sendVehicle:
            return vehicles.contains { $0.kind == .emergency } ? nil : "You don't have a \(info.vehicle(.emergency).name)."
        case .callStation:
            return finishedCount(.fireStation) > 0 ? nil : "You don't have a \(info.building(.fireStation).name)."
        case .hireHelp:
            let cost = Disasters.hireCost(townLevel)
            return stock.coins >= cost ? nil : "Need \(cost - stock.coins) more \(info.coins)."
        case .rebuild:
            guard let b = disasterBuilding(d) else { return "It's gone." }
            return stock.covers(rebuildCost(b)) ? nil : "Need \(info.describe(stock.shortfall(for: rebuildCost(b)))) more."
        default: return nil
        }
    }

    func moveHint(_ m: DisasterMove) -> String {
        switch m {
        case .sendVehicle: return "The best chance."
        case .callStation: return "A very good chance."
        case .hireHelp: return "A good chance."
        case .everyone: return "Free, but risky, and everyone gets tired."
        case .peopleFirst: return "Nobody gets hurt, but the building might be lost."
        case .buildingFirst: return "Might save the building, but someone could get hurt."
        case .rebuild: return "Back in 2 days."
        case .repairSlowly: return "Free, but closed for a while."
        case .clearAway: return "Frees the land. You get some \(info.materials) back."
        }
    }

    mutating func disasterMove(_ m: DisasterMove) -> ActionResult {
        guard var d = activeDisaster else { disaster = nil; return ActionResult(ok: false, message: "The emergency is over.") }
        guard disasterMoves(d).contains(m) else { return ActionResult(ok: false, message: "Not now.") }
        if let problem = moveCheck(m, d) { return ActionResult(ok: false, message: problem) }
        let bName = disasterBuilding(d).map { name(of: $0) } ?? "the building"
        switch m {
        case .sendVehicle, .callStation, .hireHelp, .everyone:
            var line: String
            switch m {
            case .sendVehicle:
                d.chance = 0.9
                line = "Sirens! The \(info.vehicle(.emergency).name) races to \(bName)."
            case .callStation:
                d.chance = 0.8
                line = "The \(info.building(.fireStation).name) crew runs to \(bName)."
            case .hireHelp:
                d.chance = 0.7
                stock.coins -= Disasters.hireCost(townLevel)
                line = "You pay a team from the next town. They arrive fast."
            default:
                d.chance = 0.45
                modifiers.append(Modifier(text: "Tired from the emergency", happiness: -3, daysLeft: 2))
                line = "Everyone grabs buckets and shovels and runs to help. It's brave, but messy."
            }
            d.step = .rescue
            disaster = d
            return ActionResult(ok: true, message: "\(line) \(disasterStatus(d))")
        case .peopleFirst, .buildingFirst:
            var line: String
            if m == .peopleFirst {
                d.damaged = roll() >= d.chance
                line = "Everyone gets out safely. " + (d.damaged ? "But \(bName) couldn't be saved." : "And the crew saved \(bName) too!")
            } else {
                d.damaged = roll() >= min(0.95, d.chance + 0.1)
                if roll() >= d.chance, let who = hurtSomeone(at: d) {
                    d.hurt = who
                    line = "\(who) got hurt getting things out, and is recovering at home. "
                } else {
                    line = "Nobody got hurt. "
                }
                line += d.damaged ? "But \(bName) couldn't be saved." : "And \(bName) is saved!"
            }
            if d.damaged {
                d.step = .aftermath
                disaster = d
                return ActionResult(ok: true, message: "\(line) \(disasterStatus(d))")
            }
            return finishDisaster(d, line + " The town pulled together. Everyone's a little prouder of \(townName) today.")
        case .rebuild, .repairSlowly, .clearAway:
            guard let i = buildings.firstIndex(where: { $0.id == d.buildingID }) else { disaster = nil; return ActionResult(ok: false, message: "It's gone.") }
            let line: String
            switch m {
            case .rebuild:
                stock = stock - rebuildCost(buildings[i])
                buildings[i].daysLeft = buildDays(2)
                buildings[i].upgrading = false
                line = "The builders start right away. \(bName) will be back in \(days(buildings[i].daysLeft))."
            case .repairSlowly:
                buildings[i].daysLeft = Disasters.slowRepairDays
                buildings[i].upgrading = false
                line = "Volunteers fix \(bName) a little every day. It's closed for \(days(Disasters.slowRepairDays))."
            default:
                let back = Catalog.stats(buildings[i].kind).cost.scaled(0.25)
                stock = stock + Resources(materials: back.materials)
                let gone = buildings[i]
                buildings.remove(at: i)
                if var list = citizens {
                    for j in list.indices where list[j].workplace == gone.id { list[j].workplace = nil }
                    citizens = list
                }
                line = "You clear \(bName) away and get \(back.materials) \(info.materials) back. Everyone who used it found a new place."
            }
            return finishDisaster(d, line)
        }
    }

    private mutating func hurtSomeone(at d: Disaster) -> String? {
        let there = people.filter { $0.workplace == d.buildingID }
        guard let c = (there.isEmpty ? people : there).randomElementSeeded(&self) else { return nil }
        let reason = "Hurt in the \(disasterKind(d).title.lowercased()). Recovering."
        change(c.id) { $0.mood = .down; $0.moodReason = reason }
        modifiers.append(Modifier(text: "Someone got hurt", happiness: -6, daysLeft: 3))
        return c.name
    }

    private mutating func finishDisaster(_ d: Disaster, _ line: String) -> ActionResult {
        disaster = nil
        disastersHandled = (disastersHandled ?? 0) + 1
        if !d.damaged && d.hurt == nil {
            grant(.hero)
            modifiers.append(Modifier(text: "Saved the day", happiness: 5, daysLeft: 3))
        }
        return ActionResult(ok: true, message: line)
    }

    // MARK: Each day

    mutating func disasterDay(into report: inout DayReport) {
        let tomorrow = day + 1
        // Nobody decided before bedtime: it goes the slow, sad way.
        if let d = activeDisaster {
            let bName = disasterBuilding(d).map { name(of: $0) } ?? "the building"
            if let i = buildings.firstIndex(where: { $0.id == d.buildingID }), d.step != .rescue || roll() < 0.6 {
                buildings[i].daysLeft = Disasters.slowRepairDays
                buildings[i].upgrading = false
            }
            disaster = nil
            modifiers.append(Modifier(text: "Nobody led the emergency", happiness: -6, daysLeft: 3))
            report.lines.append("Nobody took charge of the \(disasterKind(d).title.lowercased()) at \(bName). Volunteers did their best, but it's closed for repairs. People wish the mayor had been there.")
            report.badNews = true
        } else {
            disaster = nil
        }
        guard disastersOn != false, day >= Disasters.startDay, plea == nil else { return }
        var chance = Disasters.baseChance
        if finishedCount(.fireStation) > 0 { chance *= 0.6 }
        if vehicles.contains(where: { Catalog.stats($0.kind).protects }) { chance *= 0.75 }
        if law(.curfew) { chance *= 0.8 }
        if weather == .storm { chance *= 2 }
        guard roll() < chance else { return }
        let targets = buildings.filter { $0.isWorking && $0.daysLeft == 0 && $0.kind != .landmark }
        guard let b = targets.randomElementSeeded(&self) else { return }
        let kindIndex = Int(roll() * Double(Disasters.kinds(theme).count)) % Disasters.kinds(theme).count
        let d = Disaster(kind: kindIndex, buildingID: b.id, day: tomorrow)
        disaster = d
        report.lines.append("Emergency! \(disasterText(Disasters.kinds(theme)[kindIndex].alarm, d)) You need to decide what to do.")
        report.badNews = true
    }
}
