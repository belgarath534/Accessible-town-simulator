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
        case .builder: return tr("Builder")
        case .growingUp: return tr("Growing Up")
        case .bigShot: return tr("Big Shot")
        case .topFloor: return tr("Top Floor")
        case .legend: return tr("Legend")
        case .bestFriend: return tr("Best Friends")
        case .popular: return tr("Everyone's Friend")
        case .butterflies: return tr("Butterflies")
        case .happilyEverAfter: return tr("Happily Ever After")
        case .makingUp: return tr("Making Up")
        case .partyAnimal: return tr("Party Animal")
        case .wholeTownParty: return tr("The Whole Town Came")
        case .lawmaker: return tr("Lawmaker")
        case .ruleBook: return tr("Rule Book")
        case .reElected: return tr("Four More Years")
        case .comeback: return tr("Second Chance")
        case .aroundTheClock: return tr("Around the Clock")
        case .everyoneWorks: return tr("Everyone Works")
        case .knowItAll: return tr("Know-It-All")
        case .fleet: return tr("Fleet")
        case .rich: return tr("Rich")
        case .joyful: return tr("Joyful Town")
        case .goodNeighbor: return tr("Good Neighbor")
        case .worldTraveler: return tr("World Traveler")
        case .fullYear: return tr("A Full Year")
        case .proudParent: return tr("Proud Parent")
        case .allGrownUp: return tr("All Grown Up")
        case .hero: return tr("Hero")
        case .holidaySpirit: return tr("Holiday Spirit")
        case .bestBuddy: return tr("Best Buddy")
        case .trickMaster: return tr("Trick Master")
        case .perfectFit: return tr("Perfect Fit")
        case .rivalBeaten: return tr("No Hard Feelings")
        case .stormChaser: return tr("Storm Chaser")
        case .onARoll: return tr("On a Roll")
        case .sisterTowns: return tr("Sister Towns")
        case .townChampion: return tr("Town Champion")
        case .dreamHome: return tr("Dream Home")
        case .storyteller: return tr("Storyteller")
        case .judge: return tr("Order in the Court")
        }
    }

    var about: String {
        switch self {
        case .builder: return tr("Own 10 buildings.")
        case .growingUp: return tr("Reach 50 people.")
        case .bigShot: return tr("Reach 150 people.")
        case .topFloor: return tr("Upgrade a building to level 5.")
        case .legend: return tr("Build the landmark.")
        case .bestFriend: return tr("Become best friends with someone.")
        case .popular: return tr("Be good friends with 10 people.")
        case .butterflies: return tr("Start dating someone.")
        case .happilyEverAfter: return tr("Become partners.")
        case .makingUp: return tr("Say sorry and be forgiven.")
        case .partyAnimal: return tr("Host a party.")
        case .wholeTownParty: return tr("Invite the whole town to a party, at least 8 people.")
        case .lawmaker: return tr("Pass a law.")
        case .ruleBook: return tr("Have 4 laws at once.")
        case .reElected: return tr("Win an election.")
        case .comeback: return tr("Lose an election and keep going.")
        case .aroundTheClock: return tr("Run a building with 3 shifts.")
        case .everyoneWorks: return tr("Have 40 or more people and nobody without a job.")
        case .knowItAll: return tr("Finish every research project.")
        case .fleet: return tr("Own 5 vehicles.")
        case .rich: return tr("Save up 5000 coins.")
        case .joyful: return tr("Reach 90 happiness.")
        case .goodNeighbor: return tr("Finish 10 requests.")
        case .worldTraveler: return tr("Get deliveries from 5 different countries.")
        case .fullYear: return tr("See all four seasons.")
        case .proudParent: return tr("Welcome a baby into your family.")
        case .allGrownUp: return tr("Watch one of your kids grow up.")
        case .hero: return tr("Handle an emergency with nobody hurt and the building saved.")
        case .holidaySpirit: return tr("Celebrate 3 holidays.")
        case .bestBuddy: return tr("Get your pet's love to 100.")
        case .trickMaster: return tr("Teach your pet every trick.")
        case .perfectFit: return tr("Have 3 residents working jobs that fit their skills.")
        case .rivalBeaten: return tr("Deal with a rival.")
        case .stormChaser: return tr("See 6 kinds of weather.")
        case .onARoll: return tr("Finish 7 daily challenges in a row.")
        case .sisterTowns: return tr("Become sister towns with your neighbor.")
        case .townChampion: return tr("Win 3 contests against your neighbor.")
        case .dreamHome: return tr("Make your home cozy enough to be a dream home.")
        case .storyteller: return tr("Finish 5 town stories.")
        case .judge: return tr("Judge 5 court cases.")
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
        list.map { tr("Achievement unlocked: \($0.title)! \($0.about)") }.joined(separator: " ")
    }
}
