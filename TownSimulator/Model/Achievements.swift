import Foundation

enum AchievementID: String, Codable, CaseIterable, Identifiable {
    case builder, growingUp, bigShot, topFloor, legend
    case bestFriend, popular, butterflies, happilyEverAfter, makingUp
    case partyAnimal, wholeTownParty, lawmaker, ruleBook, reElected, comeback
    case aroundTheClock, everyoneWorks, knowItAll, fleet, rich, joyful, goodNeighbor
    case worldTraveler, fullYear
    case proudParent, allGrownUp, hero, holidaySpirit, bestBuddy, trickMaster
    case perfectFit, rivalBeaten, stormChaser, onARoll, sisterTowns, townChampion
    case dreamHome, storyteller, judge

    var id: String { rawValue }

    var title: String {
        switch self {
        case .builder: return "Builder"
        case .growingUp: return "Growing Up"
        case .bigShot: return "Big Shot"
        case .topFloor: return "Top Floor"
        case .legend: return "Legend"
        case .bestFriend: return "Best Friends"
        case .popular: return "Everyone's Friend"
        case .butterflies: return "Butterflies"
        case .happilyEverAfter: return "Happily Ever After"
        case .makingUp: return "Making Up"
        case .partyAnimal: return "Party Animal"
        case .wholeTownParty: return "The Whole Town Came"
        case .lawmaker: return "Lawmaker"
        case .ruleBook: return "Rule Book"
        case .reElected: return "Four More Years"
        case .comeback: return "Second Chance"
        case .aroundTheClock: return "Around the Clock"
        case .everyoneWorks: return "Everyone Works"
        case .knowItAll: return "Know-It-All"
        case .fleet: return "Fleet"
        case .rich: return "Rich"
        case .joyful: return "Joyful Town"
        case .goodNeighbor: return "Good Neighbor"
        case .worldTraveler: return "World Traveler"
        case .fullYear: return "A Full Year"
        case .proudParent: return "Proud Parent"
        case .allGrownUp: return "All Grown Up"
        case .hero: return "Hero"
        case .holidaySpirit: return "Holiday Spirit"
        case .bestBuddy: return "Best Buddy"
        case .trickMaster: return "Trick Master"
        case .perfectFit: return "Perfect Fit"
        case .rivalBeaten: return "No Hard Feelings"
        case .stormChaser: return "Storm Chaser"
        case .onARoll: return "On a Roll"
        case .sisterTowns: return "Sister Towns"
        case .townChampion: return "Town Champion"
        case .dreamHome: return "Dream Home"
        case .storyteller: return "Storyteller"
        case .judge: return "Order in the Court"
        }
    }

    var about: String {
        switch self {
        case .builder: return "Own 10 buildings."
        case .growingUp: return "Reach 50 people."
        case .bigShot: return "Reach 150 people."
        case .topFloor: return "Upgrade a building to level 5."
        case .legend: return "Build the landmark."
        case .bestFriend: return "Become best friends with someone."
        case .popular: return "Be good friends with 10 people."
        case .butterflies: return "Start dating someone."
        case .happilyEverAfter: return "Become partners."
        case .makingUp: return "Say sorry and be forgiven."
        case .partyAnimal: return "Host a party."
        case .wholeTownParty: return "Invite the whole town to a party, at least 8 people."
        case .lawmaker: return "Pass a law."
        case .ruleBook: return "Have 4 laws at once."
        case .reElected: return "Win an election."
        case .comeback: return "Lose an election and keep going."
        case .aroundTheClock: return "Run a building with 3 shifts."
        case .everyoneWorks: return "Have 40 or more people and nobody without a job."
        case .knowItAll: return "Finish every research project."
        case .fleet: return "Own 5 vehicles."
        case .rich: return "Save up 5000 coins."
        case .joyful: return "Reach 90 happiness."
        case .goodNeighbor: return "Finish 10 requests."
        case .worldTraveler: return "Get deliveries from 5 different countries."
        case .fullYear: return "See all four seasons."
        case .proudParent: return "Welcome a baby into your family."
        case .allGrownUp: return "Watch one of your kids grow up."
        case .hero: return "Handle an emergency with nobody hurt and the building saved."
        case .holidaySpirit: return "Celebrate 3 holidays."
        case .bestBuddy: return "Get your pet's love to 100."
        case .trickMaster: return "Teach your pet every trick."
        case .perfectFit: return "Have 3 residents working jobs that fit their skills."
        case .rivalBeaten: return "Deal with a rival."
        case .stormChaser: return "See 6 kinds of weather."
        case .onARoll: return "Finish 7 daily challenges in a row."
        case .sisterTowns: return "Become sister towns with your neighbor."
        case .townChampion: return "Win 3 contests against your neighbor."
        case .dreamHome: return "Make your home cozy enough to be a dream home."
        case .storyteller: return "Finish 5 town stories."
        case .judge: return "Judge 5 court cases."
        }
    }
}

extension GameState {
    var unlocked: [AchievementID] { achievements ?? [] }

    func has(_ a: AchievementID) -> Bool { unlocked.contains(a) }

    /// Gives an achievement that comes from a moment, like winning an election.
    mutating func grant(_ a: AchievementID) {
        if !has(a) { achievements = unlocked + [a] }
    }

    private func earned(_ a: AchievementID, _ e: Economy) -> Bool {
        switch a {
        case .builder: return buildings.count >= 10
        case .growingUp: return population >= 50
        case .bigShot: return population >= 150
        case .topFloor: return buildings.contains { $0.level >= 5 }
        case .legend: return landmarkBuilt
        case .bestFriend: return people.contains { $0.friendship >= 80 }
        case .popular: return people.filter { $0.friendship >= 60 }.count >= 10
        case .butterflies: return people.contains { $0.romance != .none }
        case .happilyEverAfter: return partner != nil
        case .partyAnimal: return lastParty != nil
        case .lawmaker: return !lawsInForce.isEmpty
        case .ruleBook: return lawsInForce.count >= 4
        case .aroundTheClock: return buildings.contains { shifts($0) >= 3 }
        case .everyoneWorks: return population >= 40 && e.unemployed == 0
        case .knowItAll: return research.count == ResearchID.allCases.count
        case .fleet: return vehicles.count >= 5
        case .rich: return stock.coins >= 5000
        case .joyful: return happiness >= 90
        case .goodNeighbor: return requestsDone >= 10
        case .worldTraveler: return (countriesTraded ?? []).count >= 5
        case .fullYear: return (seasonsSeen ?? []).count >= 4
        case .proudParent: return !kids.isEmpty || !grownKids.isEmpty
        case .perfectFit: return perfectFits >= 3
        case .stormChaser: return (seenWeather ?? []).count >= 6
        case .makingUp, .wholeTownParty, .reElected, .comeback, .allGrownUp, .hero, .holidaySpirit, .bestBuddy, .trickMaster,
             .rivalBeaten, .onARoll, .sisterTowns, .townChampion, .dreamHome, .storyteller, .judge: return false   // granted when they happen
        }
    }

    /// Checks for new achievements and returns any just unlocked.
    mutating func checkAchievements() -> [AchievementID] {
        let e = economy()
        let new = AchievementID.allCases.filter { !has($0) && earned($0, e) }
        if !new.isEmpty { achievements = unlocked + new }
        return new
    }

    static func announce(_ list: [AchievementID]) -> String {
        list.map { "Achievement unlocked: \($0.title)! \($0.about)" }.joined(separator: " ")
    }
}
