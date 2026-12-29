import Foundation

/// A tiny random number generator that is saved with the game, so a loaded game continues the same way.
struct SeededRNG: RandomNumberGenerator, Codable, Equatable {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

struct Building: Codable, Identifiable, Equatable {
    var id: Int
    var kind: BuildingKind
    /// Wheat Field 1, Wheat Field 2 …
    var number: Int
    /// The level it works at now. While upgrading it keeps working at this level.
    var level: Int = 1
    /// Days of work left; 0 means nothing is being built.
    var daysLeft: Int
    var upgrading = false
    /// Extra shifts give more jobs. Optional so older saves still load.
    var shifts: Int?
    /// Gets workers before other buildings.
    var hireFirst: Bool?

    var isWorking: Bool { daysLeft == 0 || upgrading }
    var isBusy: Bool { daysLeft > 0 }
}

struct Vehicle: Codable, Identifiable, Equatable {
    var id: Int
    var kind: VehicleKind
    var nickname: String
}

struct Modifier: Codable, Equatable {
    var text: String
    var happiness: Int
    var daysLeft: Int
}

enum RequestGoal: Codable, Equatable {
    case build(BuildingKind, baseline: Int)
    case population(Int)
    case foodStock(Int)
    case vehicle(VehicleKind, baseline: Int)
}

struct ResidentRequest: Codable, Equatable {
    var resident: String
    var role: String
    var goal: RequestGoal
    var reward: Resources
    /// The resident who asked, when it was one of the people you can talk to.
    var citizenID: Int?
}

struct DayReport: Codable, Equatable {
    var day: Int
    var summary: String
    var lines: [String]
    var levelUp = false
    var won = false
    var goodNews = false
    var badNews = false
    var finishedSomething = false
}

struct GameState: Codable, Equatable {
    var version = 1
    var theme: ThemeID
    var townName: String
    var day = 1
    var stock = Catalog.startingStock
    var population = Catalog.startingPopulation
    var happiness = 60.0
    var townLevel = 0
    var buildings: [Building] = []
    var vehicles: [Vehicle] = []
    var modifiers: [Modifier] = []
    var request: ResidentRequest?
    var daysUntilRequest = 2
    var requestsDone = 0
    var landmarkBuilt = false
    /// Land bought so far. Optional so towns saved before land could be bought still load.
    var landPurchases: Int?
    // Added in the people update. Optional, so older saves still load.
    var citizens: [Citizen]?
    var researched: [ResearchID]?
    var researching: ResearchJob?
    var tradeDay: Int?
    var tradesUsed: Int?
    var lastFestival: Int?
    // Parties. Optional, so older saves still load.
    var party: Party?
    var lastParty: Int?
    /// Your partner needs you today.
    var plea: Plea?
    // Copied from Settings before each day ends. nil means on.
    var partnerPleasOn: Bool?
    var missingYouOn: Bool?
    var electionsOn: Bool?
    // Laws and elections.
    var laws: [LawID]?
    var vote: Vote?
    var lastElection: Int?
    // Seasons, deliveries and achievements. Optional so older saves still load.
    /// The real month (1 to 12) when seasons follow the calendar; nil when they pass in the game.
    var realMonth: Int?
    var lastSeason: Season?
    var seasonsSeen: [Season]?
    var deliveries: [Delivery]?
    var countriesTraded: [String]?
    var achievements: [AchievementID]?
    // Families, disasters, holidays, pets, rivals, weather, challenges and the neighbor town.
    // All optional so older saves still load.
    var realDay: Int?
    var realYear: Int?
    var children: [Child]?
    /// The day your baby arrives.
    var babyDue: Int?
    var lastFamilyDinner: Int?
    /// Days in a row the town ran out of food. People only start leaving on the second day.
    var hungryDays: Int?
    var disaster: Disaster?
    var disastersOn: Bool?
    var holidaysDone: [String]?
    var holidaysCelebrated: Int?
    var pet: Pet?
    var rivalID: Int?
    var rivalStrength: Int?
    var lastSale: Int?
    /// Who runs against you in the next election.
    var challengerID: Int?
    var weather: Weather?
    var tomorrowWeather: Weather?
    var seenWeather: [Weather]?
    var challenge: Challenge?
    var challengeStreak: Int?
    var challengesWon: Int?
    var startedDay: Int?
    var startedToday: Int?
    var neighbor: Neighbor?
    var disastersHandled: Int?
    /// Names the player chose for a world of their own; nil for the five ready-made worlds.
    var custom: CustomWorld?
    /// Tax level set in the Town Hall; nil means normal.
    var taxes: TaxRate?
    /// The mayor's own house.
    var home: MayorHome?
    /// Town stories: the one going on, and how many you've finished.
    var quest: QuestProgress?
    var questsDone: [String]?
    var nextQuestDay: Int?
    /// The mayor's phone.
    var phone: [PhoneText]?
    var phoneOn: Bool?
    /// Court day.
    var courtCase: CourtCase?
    var casesJudged: Int?
    var nextCourtDay: Int?
    var lastRuling: String?
    var reports: [DayReport] = []
    var nextID = 1
    var rng: SeededRNG

    var info: ThemeInfo { custom.map { $0.apply(to: Themes.info(theme)) } ?? Themes.info(theme) }

    init(theme: ThemeID, townName: String? = nil, custom: CustomWorld? = nil, seed: UInt64 = UInt64.random(in: 1...UInt64.max)) {
        self.theme = theme
        self.custom = custom?.cleaned()
        self.rng = SeededRNG(state: seed)
        let info = Themes.info(theme)
        let trimmed = townName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.townName = trimmed.isEmpty ? info.defaultTownName : trimmed
        for kind in [BuildingKind.house, .house, .foodMaker, .materialMaker, .energyMaker] {
            addBuilding(kind, daysLeft: 0)
        }
        _ = updateCitizens()
    }

    // MARK: - Naming

    func name(of b: Building) -> String { tr("\(info.building(b.kind).name) \(b.number)") }

    func name(of v: Vehicle) -> String { tr("\(v.nickname) the \(info.vehicle(v.kind).name)") }

    var levelName: String { info.levelName(townLevel) }

    // MARK: - Counting

    var landBought: Int { landPurchases ?? 0 }

    var landLimit: Int { Catalog.landLimit(townLevel: townLevel) + Catalog.plotsPerPurchase * landBought }

    var nextLandCost: Resources { Catalog.landCost(purchased: landBought).scaled(law(.buildAnywhere) ? 0.7 : 1) }

    var garageSlots: Int {
        buildings.filter { $0.isWorking }.reduce(0) { $0 + Catalog.stats($1.kind).garageSlots * $1.level }
    }

    func finishedCount(_ kind: BuildingKind) -> Int {
        buildings.filter { $0.kind == kind && $0.isWorking }.count
    }

    var nextLevelPopulation: Int? {
        townLevel + 1 < Catalog.levelPopulation.count ? Catalog.levelPopulation[townLevel + 1] : nil
    }

    @discardableResult
    mutating func addBuilding(_ kind: BuildingKind, daysLeft: Int) -> Building {
        let number = (buildings.filter { $0.kind == kind }.map(\.number).max() ?? 0) + 1
        let b = Building(id: nextID, kind: kind, number: number, daysLeft: daysLeft)
        nextID += 1
        buildings.append(b)
        return b
    }

    mutating func roll() -> Double { Double.random(in: 0..<1, using: &rng) }
}
