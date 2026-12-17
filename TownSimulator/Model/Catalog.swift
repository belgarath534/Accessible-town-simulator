import Foundation

// MARK: - Basic types shared by every world

/// The three things a town stores up. Power is not stored: it is made and used each day.
struct Resources: Codable, Equatable {
    var coins: Int = 0
    var food: Int = 0
    var materials: Int = 0

    static func + (a: Resources, b: Resources) -> Resources {
        Resources(coins: a.coins + b.coins, food: a.food + b.food, materials: a.materials + b.materials)
    }

    static func - (a: Resources, b: Resources) -> Resources {
        Resources(coins: a.coins - b.coins, food: a.food - b.food, materials: a.materials - b.materials)
    }

    func scaled(_ factor: Double) -> Resources {
        Resources(coins: Int((Double(coins) * factor).rounded()),
                  food: Int((Double(food) * factor).rounded()),
                  materials: Int((Double(materials) * factor).rounded()))
    }

    /// True when every amount here is at least the matching amount in `cost`.
    func covers(_ cost: Resources) -> Bool {
        coins >= cost.coins && food >= cost.food && materials >= cost.materials
    }

    /// How much is still missing to pay `cost` (zero where there is enough).
    func shortfall(for cost: Resources) -> Resources {
        Resources(coins: max(0, cost.coins - coins),
                  food: max(0, cost.food - food),
                  materials: max(0, cost.materials - materials))
    }

    var isZero: Bool { coins == 0 && food == 0 && materials == 0 }
}

enum BuildingCategory: String, Codable, CaseIterable {
    case homes, work, services, special
}

enum BuildingKind: String, Codable, CaseIterable {
    case house, apartment
    case foodMaker, materialMaker, energyMaker, market
    case park, clinic, school, garage
    case landmark
    // Added in the people update.
    case restaurant, museum, stadium, airport
    case library, fireStation, hotel, theater, townHall
}

enum VehicleKind: String, Codable, CaseIterable {
    case transport, hauler, trader
    case emergency, tour, builder
}

// MARK: - Numbers for each building (the same in every world; only the names change)

struct BuildingStats {
    var category: BuildingCategory
    var cost: Resources
    var days: Int
    var housing = 0
    var jobs = 0
    var makes = Resources()
    var energyMade = 0
    var energyUse = 0
    var happiness = 0
    var upkeep = 0
    var unlockLevel = 0
    var garageSlots = 0
    /// Extra output for every workplace, in percent, per level.
    var productionBonus = 0
    var onlyOne = false
    var maxLevel = 5
}

struct VehicleStats {
    var cost: Resources
    var upkeep: Int
    var happiness = 0
    /// Percent added to food and materials output.
    var haulBonus = 0
    var coinsPerDay = 0
    /// Fewer bad surprises, like a fire station.
    var protects = false
    /// New buildings and upgrades take a day less.
    var buildsFaster = false
    var unlockLevel = 0
}

enum Catalog {
    static let maxLevel = 5

    static func stats(_ kind: BuildingKind) -> BuildingStats {
        switch kind {
        case .house:
            return BuildingStats(category: .homes, cost: Resources(coins: 60, materials: 15), days: 1,
                                 housing: 4, energyUse: 1)
        case .apartment:
            return BuildingStats(category: .homes, cost: Resources(coins: 180, materials: 60), days: 3,
                                 housing: 12, energyUse: 3, upkeep: 2, unlockLevel: 2)
        case .foodMaker:
            return BuildingStats(category: .work, cost: Resources(coins: 50, materials: 10), days: 2,
                                 jobs: 2, makes: Resources(food: 10), energyUse: 1)
        case .materialMaker:
            return BuildingStats(category: .work, cost: Resources(coins: 70, materials: 5), days: 2,
                                 jobs: 3, makes: Resources(materials: 6), energyUse: 2)
        case .energyMaker:
            return BuildingStats(category: .work, cost: Resources(coins: 80, materials: 20), days: 2,
                                 jobs: 1, energyMade: 15)
        case .market:
            return BuildingStats(category: .work, cost: Resources(coins: 100, materials: 30), days: 2,
                                 jobs: 2, makes: Resources(coins: 16), energyUse: 2, unlockLevel: 1)
        case .park:
            return BuildingStats(category: .services, cost: Resources(coins: 60, materials: 20), days: 1,
                                 happiness: 6, upkeep: 1)
        case .clinic:
            return BuildingStats(category: .services, cost: Resources(coins: 150, materials: 50), days: 3,
                                 jobs: 2, energyUse: 2, happiness: 8, upkeep: 3, unlockLevel: 1)
        case .school:
            return BuildingStats(category: .services, cost: Resources(coins: 200, materials: 70), days: 3,
                                 jobs: 2, energyUse: 2, upkeep: 3, unlockLevel: 2, productionBonus: 10)
        case .garage:
            return BuildingStats(category: .services, cost: Resources(coins: 120, materials: 40), days: 2,
                                 energyUse: 1, upkeep: 1, garageSlots: 2)
        case .restaurant:
            return BuildingStats(category: .services, cost: Resources(coins: 90, materials: 25), days: 2,
                                 jobs: 2, makes: Resources(coins: 8), energyUse: 1, happiness: 4, unlockLevel: 1)
        case .museum:
            return BuildingStats(category: .services, cost: Resources(coins: 250, materials: 90), days: 3,
                                 jobs: 2, makes: Resources(coins: 10), energyUse: 2, happiness: 8, upkeep: 3, unlockLevel: 3)
        case .stadium:
            return BuildingStats(category: .special, cost: Resources(coins: 600, materials: 250), days: 5,
                                 jobs: 4, makes: Resources(coins: 22), energyUse: 4, happiness: 15, upkeep: 5, unlockLevel: 5)
        case .airport:
            return BuildingStats(category: .special, cost: Resources(coins: 1200, materials: 400), days: 6,
                                 jobs: 6, makes: Resources(coins: 45), energyUse: 6, upkeep: 6, unlockLevel: 6)
        case .library:
            return BuildingStats(category: .services, cost: Resources(coins: 140, materials: 45), days: 2,
                                 jobs: 1, energyUse: 1, happiness: 5, upkeep: 2, unlockLevel: 2)
        case .fireStation:
            return BuildingStats(category: .services, cost: Resources(coins: 130, materials: 50), days: 2,
                                 jobs: 3, energyUse: 1, happiness: 2, upkeep: 2, unlockLevel: 1)
        case .hotel:
            return BuildingStats(category: .work, cost: Resources(coins: 300, materials: 100), days: 3,
                                 jobs: 3, makes: Resources(coins: 18), energyUse: 3, upkeep: 2, unlockLevel: 3)
        case .theater:
            return BuildingStats(category: .services, cost: Resources(coins: 350, materials: 120), days: 4,
                                 jobs: 3, makes: Resources(coins: 12), energyUse: 2, happiness: 10, upkeep: 3, unlockLevel: 4)
        case .townHall:
            return BuildingStats(category: .services, cost: Resources(coins: 200, materials: 60), days: 3,
                                 jobs: 2, energyUse: 1, upkeep: 2, unlockLevel: 1, onlyOne: true)
        case .landmark:
            return BuildingStats(category: .special, cost: Resources(coins: 2500, materials: 900), days: 8,
                                 energyUse: 5, happiness: 20, unlockLevel: 4, onlyOne: true, maxLevel: 1)
        }
    }

    static func stats(_ kind: VehicleKind) -> VehicleStats {
        switch kind {
        case .transport:
            return VehicleStats(cost: Resources(coins: 80, materials: 20), upkeep: 2, happiness: 3)
        case .hauler:
            return VehicleStats(cost: Resources(coins: 120, materials: 30), upkeep: 3, haulBonus: 10)
        case .trader:
            return VehicleStats(cost: Resources(coins: 150, materials: 20), upkeep: 2, coinsPerDay: 10, unlockLevel: 1)
        case .emergency:
            return VehicleStats(cost: Resources(coins: 160, materials: 40), upkeep: 3, happiness: 1, protects: true, unlockLevel: 1)
        case .tour:
            return VehicleStats(cost: Resources(coins: 260, materials: 40), upkeep: 3, happiness: 2, coinsPerDay: 18, unlockLevel: 3)
        case .builder:
            return VehicleStats(cost: Resources(coins: 220, materials: 80), upkeep: 4, buildsFaster: true, unlockLevel: 2)
        }
    }

    /// Population needed for each town level.
    /// The landmark unlocks at level 4. Levels 5 to 7 keep the town growing after you win.
    static let levelPopulation = [0, 12, 30, 55, 90, 140, 200, 280]

    static func levelMultiplier(_ level: Int) -> Double { 1.0 + 0.6 * Double(level - 1) }
    static func sizeMultiplier(_ level: Int) -> Double { 1.0 + 0.5 * Double(level - 1) }
    /// Bigger buildings use more power, but gently, so an upgrade never needs a new power plant on its own.
    static func energyMultiplier(_ level: Int) -> Double { 1.0 + 0.25 * Double(level - 1) }

    static func upgradeCost(_ kind: BuildingKind, toLevel level: Int) -> Resources {
        stats(kind).cost.scaled(0.75 * Double(level))
    }

    static func landLimit(townLevel: Int) -> Int { 12 + 6 * townLevel }

    /// Plots added by each land purchase.
    static let plotsPerPurchase = 3

    /// The price of the next land purchase: a little more each time.
    static func landCost(purchased: Int) -> Resources {
        let factor = pow(1.3, Double(purchased))
        return Resources(coins: Int((150 * factor).rounded()), materials: Int((40 * factor).rounded()))
    }

    static let startingStock = Resources(coins: 200, food: 30, materials: 40)
    static let startingPopulation = 6
}
