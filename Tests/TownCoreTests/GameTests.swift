import XCTest
@testable import TownCore

/// A simple player: keeps food and power up, adds homes and jobs in balance, then saves for the landmark.
func botTurn(_ g: inout GameState) {
    for _ in 0..<4 {
        let e = g.economy()
        let home: BuildingKind = g.townLevel >= 2 ? .apartment : .house
        let pending = g.buildings.filter { !$0.isWorking }.map(\.kind)
        var wish: [BuildingKind] = []
        if g.check(.landmark) == .ok { wish.append(.landmark) }
        if e.energyMade < e.energyUsed + 2 && !pending.contains(.energyMaker) { wish.append(.energyMaker) }
        if e.net.food < 2 && !pending.contains(.foodMaker) { wish.append(.foodMaker) }
        if g.population + 2 >= e.housing && !pending.contains(home) { wish.append(home) }
        if e.happinessTarget < 60 { wish.append(g.townLevel >= 1 && g.finishedCount(.clinic) == 0 ? .clinic : .park) }
        if e.unemployed >= 3 {
            if e.net.materials < 10 { wish.append(.materialMaker) }
            if g.townLevel >= 1 { wish.append(.market) }
        }
        if g.townLevel >= 2 && g.finishedCount(.school) < 1 { wish.append(.school) }
        if g.finishedCount(.garage) == 0 && g.townLevel >= 1 { wish.append(.garage) }
        if g.townLevel >= 4 && !g.buildings.contains(where: { $0.kind == .landmark }) {
            wish = wish.filter { $0 == .landmark || $0 == .foodMaker || $0 == .energyMaker }
        }
        var did = false
        for w in wish where g.build(w).ok { did = true; break }
        if !did, g.townLevel < 4, g.vehicles.count < g.garageSlots {
            for k in [VehicleKind.hauler, .trader, .transport] where g.buy(k).ok { did = true; break }
        }
        if !did, g.buildings.count >= g.landLimit, g.townLevel >= 2,
           let old = g.buildings.first(where: { $0.kind == .house && $0.isWorking }),
           g.stock.covers(Catalog.stats(.apartment).cost + Catalog.stats(.house).cost) {
            _ = g.demolish(old.id)
            did = g.build(.apartment).ok
        }
        if !did, g.buildings.count >= g.landLimit, g.townLevel >= 3, g.stock.covers(g.nextLandCost + Catalog.stats(.landmark).cost) || g.townLevel < 4 && g.stock.covers(g.nextLandCost) {
            // A real mayor buys more land when the town is full.
            did = g.buyLand().ok
        }
        if !did, g.buildings.count >= g.landLimit {
            // Out of land: upgrade instead, homes first, then whatever is busiest.
            let order: [BuildingKind] = wish + [home, .house, .foodMaker, .energyMaker, .market]
            outer: for k in order {
                for b in g.buildings where b.kind == k && b.daysLeft == 0 && b.level < 3 {
                    if g.upgrade(b.id).ok { did = true; break outer }
                }
            }
        }
        if !did { break }
    }
}

final class GameTests: XCTestCase {
    func testNewTownStartsHealthy() {
        for t in ThemeID.allCases {
            let g = GameState(theme: t, seed: 1)
            let e = g.economy()
            XCTAssertGreaterThanOrEqual(e.net.food, 0, "\(t) starts starving")
            XCTAssertGreaterThan(e.net.coins, 0)
            XCTAssertFalse(e.energyShort)
            XCTAssertEqual(g.townName, g.info.defaultTownName)
        }
    }

    func testEveryNameExists() {
        for t in ThemeID.allCases {
            let i = Themes.info(t)
            for k in BuildingKind.allCases { XCTAssertNotNil(i.buildings[k], "\(t) \(k)") }
            for k in VehicleKind.allCases { XCTAssertNotNil(i.vehicles[k], "\(t) \(k)") }
            XCTAssertEqual(i.levelNames.count, Catalog.levelPopulation.count)
        }
    }

    func testSaveAndLoad() throws {
        var g = GameState(theme: .space, seed: 7)
        for _ in 0..<20 { botTurn(&g); _ = g.endDay() }
        let data = try JSONEncoder().encode(g)
        let back = try JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(g, back)
        var a = g, b = back
        for _ in 0..<10 { _ = a.endDay(); _ = b.endDay() }
        XCTAssertEqual(a, b, "a loaded game should continue exactly the same way")
    }

    func testCancelGivesEverythingBack() {
        var g = GameState(theme: .ocean, seed: 4)
        let before = g.stock
        XCTAssertTrue(g.build(.park).ok)
        let id = g.buildings.last!.id
        XCTAssertTrue(g.cancel(id).ok)
        XCTAssertEqual(g.stock, before)
        XCTAssertFalse(g.buildings.contains { $0.id == id })
        let house = g.buildings.first { $0.kind == .house }!
        XCTAssertTrue(g.upgrade(house.id).ok)
        XCTAssertTrue(g.cancel(house.id).ok)
        XCTAssertEqual(g.stock, before)
        XCTAssertEqual(g.buildings.first { $0.id == house.id }?.level, 1)
    }

    func testBuyingLand() {
        var g = GameState(theme: .city, seed: 9)
        let before = g.landLimit
        let firstCost = g.nextLandCost
        g.stock = Resources(coins: 5000, food: 0, materials: 5000)
        XCTAssertTrue(g.buyLand().ok)
        XCTAssertEqual(g.landLimit, before + Catalog.plotsPerPurchase)
        XCTAssertGreaterThan(g.nextLandCost.coins, firstCost.coins)
        g.stock = Resources()
        XCTAssertFalse(g.buyLand().ok)
    }

    func testOldSavesStillLoad() throws {
        var g = GameState(theme: .farm, seed: 2)
        g.landPurchases = nil
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(g)) as! [String: Any]
        json.removeValue(forKey: "landPurchases")
        let back = try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(back.landBought, 0)
    }

    func testUpgradeCountsForRequest() {
        var g = GameState(theme: .city, seed: 5)
        g.stock = Resources(coins: 5000, food: 500, materials: 5000)
        let house = g.buildings.first { $0.kind == .house }!
        g.request = ResidentRequest(resident: "Maya", role: "chef", goal: .build(.house, baseline: g.levelTotal(.house)), reward: Resources(coins: 50))
        XCTAssertTrue(g.upgrade(house.id).ok)
        XCTAssertFalse(g.requestMet(g.request!))
        _ = g.endDay()
        XCTAssertNil(g.request, "the finished upgrade should complete the request")
    }

    func testBuildingsReachLevelFive() {
        var g = GameState(theme: .ocean, seed: 6)
        g.stock = Resources(coins: 99999, food: 9999, materials: 99999)
        let id = g.buildings.first { $0.kind == .house }!.id
        for _ in 0..<10 { _ = g.upgrade(id); _ = g.endDay() }
        XCTAssertEqual(g.buildings.first { $0.id == id }?.level, 5)
    }

    func testTownStartsWithPeople() {
        let g = GameState(theme: .city, seed: 11)
        XCTAssertEqual(g.people.count, 4)
        XCTAssertEqual(Set(g.people.map(\.name)).count, g.people.count, "names are unique")
    }

    func testOldSaveGetsPeopleQuietly() {
        var g = GameState(theme: .city, seed: 12)
        g.citizens = nil
        g.population = 100
        g.day = 50
        let lines = g.updateCitizens()
        XCTAssertEqual(g.people.count, g.targetCitizenCount)
        XCTAssertEqual(lines.count, 1)
    }

    func testTalkingOncePerDay() {
        var g = GameState(theme: .farm, seed: 13)
        let c = g.people[0]
        XCTAssertTrue(g.talk(c.id).ok)
        let after = g.citizen(c.id)!.friendship
        XCTAssertGreaterThan(after, c.friendship)
        _ = g.talk(c.id)
        XCTAssertEqual(g.citizen(c.id)!.friendship, after, "only the first talk of the day counts")
        _ = g.endDay()
        _ = g.talk(c.id)
        XCTAssertGreaterThan(g.citizen(c.id)!.friendship, after)
    }

    func testFavoriteGiftCountsMore() {
        var g = GameState(theme: .space, seed: 14)
        g.stock.coins = 1000
        let a = g.people[0], b = g.people[1]
        _ = g.give(a.id, gift: a.favoriteGift)
        _ = g.give(b.id, gift: (b.favoriteGift + 1) % 3)
        XCTAssertEqual(g.citizen(a.id)!.friendship - a.friendship, 12)
        XCTAssertEqual(g.citizen(b.id)!.friendship - b.friendship, 5)
        XCTAssertFalse(g.give(a.id, gift: 0).ok, "one gift a day")
    }

    func testRomanceFromFriendsToPartners() {
        var g = GameState(theme: .ocean, seed: 15)
        g.stock.coins = 5000
        let id = g.people[0].id
        XCTAssertFalse(g.ask(id).ok, "strangers say no")
        var guardDays = 0
        while g.citizen(id)!.romance != .partner && guardDays < 200 {
            if g.activePlea != nil { _ = g.answerPlea(.hug) }
            _ = g.talk(id)
            _ = g.give(id, gift: g.citizen(id)!.favoriteGift)
            switch g.dateAction(g.citizen(id)!) {
            case .ask: if g.citizen(id)!.friendship >= 50 { _ = g.ask(id) }
            case .goOut: _ = g.goOnDate(id, at: g.favoritePlace(g.citizen(id)!))
            case .askPartner: XCTAssertTrue(g.askPartner(id).ok)
            case .none: break
            }
            g.stock.food = 999
            _ = g.endDay()
            guardDays += 1
        }
        XCTAssertEqual(g.partner?.id, id)
        XCTAssertEqual(g.dateAction(g.people.first { $0.id != id }!), .none, "only one relationship at a time")
        XCTAssertTrue(g.economy().happinessReasons.contains { $0.0.contains("lovely couple") })
        XCTAssertTrue(g.breakUp(id).ok)
        XCTAssertNil(g.partner)
    }

    func testResearchTradeAndFestival() {
        var g = GameState(theme: .city, seed: 16)
        g.stock = Resources(coins: 5000, food: 500, materials: 5000)
        XCTAssertFalse(g.startResearch(.farming).ok, "needs a school")
        g.addBuilding(.school, daysLeft: 0)
        g.addBuilding(.market, daysLeft: 0)
        g.addBuilding(.park, daysLeft: 0)
        let foodBefore = g.economy().made.food
        XCTAssertTrue(g.startResearch(.farming).ok)
        XCTAssertFalse(g.startResearch(.power).ok, "one at a time")
        for _ in 0..<4 { _ = g.endDay() }
        XCTAssertTrue(g.has(.farming))
        XCTAssertGreaterThan(g.economy().made.food, foodBefore)

        XCTAssertTrue(g.trade(.sellFood).ok)
        XCTAssertFalse(g.trade(.sellFood).ok, "one trade per shop per day")
        _ = g.endDay()
        XCTAssertTrue(g.trade(.buyMaterials).ok)

        XCTAssertTrue(g.holdFestival().ok)
        XCTAssertFalse(g.holdFestival().ok)
        XCTAssertTrue(g.modifiers.contains { $0.text == "Festival" })
    }

    func testCannotBuildWithoutMoney() {
        var g = GameState(theme: .farm, seed: 3)
        g.stock = Resources()
        let r = g.build(.house)
        XCTAssertFalse(r.ok)
        XCTAssertTrue(r.message.contains("Need"))
    }

    func testBotCanWin() {
        for t in ThemeID.allCases {
            for seed in 1...5 as ClosedRange<UInt64> {
                var g = GameState(theme: t, seed: seed)
                var wonOn: Int?
                for _ in 0..<400 {
                    botTurn(&g)
                    let r = g.endDay()
                    if r.won { wonOn = g.day; break }
                }
                print("\(t) seed \(seed): day \(g.day), pop \(g.population), level \(g.townLevel), happy \(Int(g.happiness)), won on \(wonOn.map(String.init) ?? "never"), stock \(g.stock)")
                XCTAssertNotNil(wonOn)
            }
        }
    }

    func testConversationsHaveChoices() {
        var g = GameState(theme: .city, townName: "Talky")
        let c = g.people[0]
        let before = c.friendship
        let r = g.converse(c.id, .aboutYou)
        XCTAssertTrue(r.ok)
        XCTAssertEqual(g.knownFacts(g.citizen(c.id)!).count, 1)
        let after = g.citizen(c.id)!.friendship
        XCTAssertNotEqual(after, before)
        // Later chats the same day still tell you things, but don't change friendship.
        _ = g.converse(c.id, .aboutYou)
        XCTAssertEqual(g.knownFacts(g.citizen(c.id)!).count, 2)
        XCTAssertEqual(g.citizen(c.id)!.friendship, after)
        for t in Topic.allCases { XCTAssertFalse(g.converse(c.id, t).message.isEmpty) }
        // Grumpy people don't like jokes, cheerful ones love them.
        XCTAssertEqual(Talk.reaction(.grumpy, .joke, friendship: 10), .dislike)
        XCTAssertEqual(Talk.reaction(.cheerful, .joke, friendship: 10), .love)
    }

    func testHangingOutOncePerDay() {
        var g = GameState(theme: .farm, townName: "Walks")
        let c = g.people[1]
        XCTAssertTrue(g.hangOut(c.id, .walk).ok)
        XCTAssertFalse(g.hangOut(c.id, .game, guess: 3).ok)
        XCTAssertGreaterThan(g.citizen(c.id)!.friendship, c.friendship)
        // The secret stays secret until you're close.
        var h = GameState(theme: .ocean, townName: "Secrets")
        let d = h.people[0]
        for _ in 0..<10 { _ = h.converse(d.id, .aboutYou) }
        XCTAssertEqual(h.knownFacts(h.citizen(d.id)!).count, h.facts(d).count - 1)
    }

    func testShiftsGiveJobsAndOldSavesLoad() {
        var g = GameState(theme: .city, townName: "Shifts")
        g.stock = g.stock + Resources(coins: 5000, materials: 5000)
        let farm = g.buildings.first { $0.kind == .foodMaker }!
        let before = g.jobs(for: farm)
        XCTAssertTrue(g.addShift(farm.id).ok)
        let after = g.jobs(for: g.buildings.first { $0.id == farm.id }!)
        XCTAssertEqual(after, before * 2)
        XCTAssertEqual(g.economy().jobs, GameState(theme: .city, townName: "x").economy().jobs + before)
        XCTAssertTrue(g.removeShift(farm.id).ok)
        // Hiring a resident there.
        let c = g.people[0]
        XCTAssertTrue(g.hire(c.id, at: farm.id).ok)
        XCTAssertEqual(g.staffNamed(g.buildings.first { $0.id == farm.id }!).map(\.id), [c.id])
        XCTAssertFalse(g.hire(c.id, at: farm.id).ok)
        // Saves keep it.
        let data = try! JSONEncoder().encode(g)
        let back = try! JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(back.citizen(c.id)?.workplace, farm.id)
        XCTAssertFalse(g.scene(farm, g.economy()).isEmpty)
    }

    func testPartnersGreetYouWarmly() {
        var g = GameState(theme: .space, townName: "Love")
        let c = g.people[0]
        g.change(c.id) { $0.romance = .partner; $0.friendship = 95 }
        let line = g.greeting(g.citizen(c.id)!)
        XCTAssertFalse(line.contains("mayor") && line.contains("Hmph. Oh, it's you"))
        XCTAssertNotEqual(line, g.greeting(c))
    }

    func testPartyWithAChosenGuestList() {
        var g = GameState(theme: .city, townName: "Party")
        g.stock.coins = 1000
        let guest = g.people[0], friendLeftOut = g.people[1]
        g.change(friendLeftOut.id) { $0.friendship = 50 }
        XCTAssertFalse(g.startParty(guests: []).ok)
        XCTAssertTrue(g.startParty(guests: [guest.id]).ok)
        XCTAssertEqual(g.stock.coins, 1000 - Parties.cost(guests: 1))
        XCTAssertTrue(g.danceWith(guest.id).ok)
        XCTAssertFalse(g.danceWith(guest.id).ok)
        XCTAssertFalse(g.danceWith(friendLeftOut.id).ok)
        XCTAssertTrue(g.toast().ok)
        XCTAssertTrue(g.partyGame().ok)
        let before = g.citizen(guest.id)!.friendship
        let report = g.endDay()
        XCTAssertNil(g.party)
        XCTAssertTrue(report.lines.first?.contains("party is over") == true)
        XCTAssertGreaterThan(g.citizen(guest.id)!.friendship, before)
        XCTAssertLessThan(g.citizen(friendLeftOut.id)!.friendship, 50)
        XCTAssertNotNil(g.partyCheck(guests: 1)) // resting
        let data = try! JSONEncoder().encode(g)
        XCTAssertEqual(try! JSONDecoder().decode(GameState.self, from: data), g)
    }

    func testPartnerNeedsYouAndHoldsAGrudge() {
        var g = GameState(theme: .city, townName: "Moods")
        g.stock.coins = 1000
        let c = g.people[0]
        g.change(c.id) { $0.romance = .partner; $0.friendship = 90 }
        // Stay away long enough and they will come to you.
        var asked = false
        for _ in 0..<12 {
            _ = g.endDay()
            if g.activePlea != nil { asked = true; break }
        }
        XCTAssertTrue(asked)
        XCTAssertTrue(g.answerPlea(.hug).ok)
        XCTAssertNil(g.activePlea)
        // Ignoring one starts a grudge; sorry only works after showing it.
        g.plea = Plea(citizenID: c.id, kind: .badDay, day: g.day, text: "Help")
        _ = g.ignorePlea()
        XCTAssertTrue(g.holdsGrudge(g.citizen(c.id)!))
        XCTAssertFalse(g.converse(c.id, .compliment).ok)
        XCTAssertFalse(g.apologize(c.id).ok)
        XCTAssertTrue(g.hangOut(c.id, .walk).ok)
        XCTAssertTrue(g.apologize(c.id).ok)
        XCTAssertFalse(g.holdsGrudge(g.citizen(c.id)!))
    }

    func testNewBuildingsAndVehicles() {
        var g = GameState(theme: .ocean, townName: "More")
        g.stock = g.stock + Resources(coins: 9000, materials: 9000)
        g.townLevel = 4
        g.landPurchases = 5
        for k in [BuildingKind.library, .fireStation, .hotel, .theater] { XCTAssertTrue(g.build(k).ok, "\(k)") }
        _ = g.build(.garage)
        for _ in 0..<5 { _ = g.endDay() }
        XCTAssertTrue(g.buy(.builder).ok)
        let r = g.build(.park)
        XCTAssertTrue(r.ok)
        XCTAssertEqual(g.buildings.last?.daysLeft, 1)
    }

    func testLawsVotesAndElections() {
        var g = GameState(theme: .farm, townName: "Laws")
        g.stock = g.stock + Resources(coins: 9000, materials: 9000)
        g.townLevel = 1
        XCTAssertTrue(g.build(.townHall).ok)
        XCTAssertFalse(g.build(.townHall).ok, "only one")
        for _ in 0..<3 { g.stock.food = 999; _ = g.endDay() }
        // Everyone loves us, so it passes.
        for c in g.people { g.change(c.id) { $0.friendship = 90 } }
        XCTAssertTrue(g.propose(.petFriendly).ok)
        XCTAssertTrue(g.hireLawyer().ok)
        _ = g.lobby(g.people[0].id)
        XCTAssertFalse(g.lobby(g.people[0].id).ok, "once each")
        for _ in 0..<Laws.voteDays { g.stock.food = 999; _ = g.endDay() }
        XCTAssertTrue(g.law(.petFriendly))
        XCTAssertNil(g.vote)
        XCTAssertTrue(g.economy().happinessReasons.contains { $0.0.contains("Pet-friendly") })
        XCTAssertTrue(g.repeal(.petFriendly).ok)
        // An election happens on schedule, and can be switched off.
        var h = GameState(theme: .city, townName: "Votes")
        var held = false
        for _ in 0..<35 {
            h.stock.food = 999
            if h.endDay().lines.contains(where: { $0.hasPrefix("Election day") }) { held = true }
        }
        XCTAssertTrue(held)
        var k = GameState(theme: .city, townName: "NoVotes")
        k.electionsOn = false
        for _ in 0..<35 {
            k.stock.food = 999
            XCTAssertFalse(k.endDay().lines.contains(where: { $0.hasPrefix("Election day") }))
        }
    }

    func testSeasonsDeliveriesAndAchievements() {
        var g = GameState(theme: .city, townName: "Year")
        XCTAssertEqual(g.season, .spring)
        g.realMonth = 1
        XCTAssertEqual(g.season, .winter)
        XCTAssertTrue(g.economy().happinessReasons.contains { $0.0 == "Cold winter" })
        g.realMonth = 7
        XCTAssertEqual(g.season, .summer)
        g.realMonth = nil
        g.stock = g.stock + Resources(coins: 9000, materials: 9000)
        g.townLevel = 1
        XCTAssertNotNil(g.orderCheck(0), "needs a shop")
        _ = g.build(.market)
        for _ in 0..<3 { g.stock.food = 999; _ = g.endDay() }
        let pick = g.countriesToday()
        XCTAssertEqual(Set(pick).count, 4)
        XCTAssertTrue(g.order(pick[0]).ok)
        XCTAssertFalse(g.order(pick[1]).ok, "one at a time without an airport")
        var arrived = false
        for _ in 0..<6 {
            g.stock.food = 999
            if g.endDay().lines.contains(where: { $0.contains("big delivery from") }) { arrived = true }
        }
        XCTAssertTrue(arrived)
        XCTAssertEqual(g.countriesTraded?.count, 1)
        // Achievements.
        XCTAssertTrue(g.has(.builder) == (g.buildings.count >= 10))
        XCTAssertTrue(g.has(.rich), "had 9000 coins when a day ended")
        XCTAssertTrue(g.checkAchievements().isEmpty, "only once")
        var fresh = GameState(theme: .space, townName: "Fresh")
        XCTAssertFalse(fresh.has(.rich))
        fresh.stock.coins = 6000
        XCTAssertTrue(fresh.checkAchievements().contains(.rich))
        // Seasons pass in the game: 60 days sees all four.
        var h = GameState(theme: .farm, townName: "Seasons")
        for _ in 0..<62 { h.stock.food = 999; _ = h.endDay() }
        XCTAssertTrue(h.has(.fullYear))
        for k in BuildingKind.allCases { XCTAssertFalse(h.ambience(Building(id: 0, kind: k, number: 1, daysLeft: 0)).isEmpty) }
    }

    func testDemoTownForScreenshots() {
        let g = GameState.demo()
        XCTAssertEqual(g.partner?.name, "Priya")
        XCTAssertNotNil(g.buildings.first { $0.kind == .stadium })
        XCTAssertNotNil(g.buildings.first { $0.kind == .townHall })
        XCTAssertNotNil(g.vote)
        XCTAssertGreaterThan(g.people.count, 10)
        XCTAssertLessThanOrEqual(g.buildings.count, g.landLimit)
        XCTAssertFalse(g.economy().energyShort)
    }
}


final class BigBatchTests: XCTestCase {
    /// A town with a partner, for family tests.
    func coupleTown(_ theme: ThemeID = .city) -> (GameState, Int) {
        var g = GameState(theme: theme, seed: 42)
        g.stock = Resources(coins: 9000, food: 9000, materials: 9000)
        let id = g.people[0].id
        g.change(id) { $0.romance = .partner; $0.friendship = 95; $0.dates = 5 }
        return (g, id)
    }

    func testBabyGrowsUpAndNeverDatesYou() {
        var (g, partner) = coupleTown()
        g.partnerPleasOn = false
        g.missingYouOn = false
        XCTAssertTrue(g.talkAboutBaby().ok)
        XCTAssertFalse(g.talkAboutBaby().ok, "one baby at a time")
        let popBefore = g.population
        for _ in 0..<Family.babyDays { g.change(partner) { $0.friendship = 95 }; _ = g.endDay() }
        XCTAssertEqual(g.kids.count, 1)
        XCTAssertGreaterThanOrEqual(g.population, popBefore)
        let k = g.kids[0]
        XCTAssertEqual(g.stage(k), .baby)
        XCTAssertTrue(g.playWith(k.id).ok)
        XCTAssertFalse(g.playWith(k.id).ok, "once a day")
        XCTAssertTrue(g.readStory(k.id).ok)
        XCTAssertTrue(g.familyDinner().ok)
        XCTAssertFalse(g.familyDinner().ok)
        XCTAssertTrue(g.renameKid(k.id, to: "Sunny").ok)
        XCTAssertTrue(g.has(AchievementID.proudParent) || g.checkAchievements().contains(.proudParent))
        g.addBuilding(.school, daysLeft: 0)
        var sawKidLine = false
        for _ in 0..<Family.grownAge {
            if let kid = g.kids.first {
                _ = g.playWith(kid.id)
                if g.stage(kid) != .baby { _ = g.helpHomework(kid.id) }
            }
            g.change(partner) { $0.grudgeUntil = nil }
            g.plea = nil
            let r = g.endDay()
            if r.lines.contains(where: { $0.contains("first real sentence") }) { sawKidLine = true }
        }
        XCTAssertTrue(sawKidLine)
        XCTAssertTrue(g.kids.isEmpty)
        guard let grown = g.grownKids.first else { return XCTFail("kid should have grown up") }
        XCTAssertEqual(grown.name, "Sunny")
        XCTAssertEqual(g.dateAction(grown), .none)
        XCTAssertFalse(g.topics(for: grown).contains(.flirt))
        XCTAssertTrue(g.has(AchievementID.allGrownUp))
    }

    func testDisasterTakesThreeChoices() {
        var g = GameState(theme: .farm, seed: 7)
        g.stock = Resources(coins: 9000, food: 9000, materials: 9000)
        let b = g.buildings.first { $0.kind == .foodMaker }!
        g.disaster = Disaster(kind: 0, buildingID: b.id, day: g.day)
        XCTAssertTrue(g.disasterStatus(g.activeDisaster!).contains("How do you respond"))
        XCTAssertFalse(g.disasterMove(.sendVehicle).ok, "needs the vehicle")
        XCTAssertFalse(g.disasterMove(.peopleFirst).ok, "respond first")
        XCTAssertTrue(g.disasterMove(.everyone).ok)
        XCTAssertEqual(g.activeDisaster?.step, .rescue)
        g.disaster?.chance = 0   // make sure it's lost
        XCTAssertTrue(g.disasterMove(.peopleFirst).ok)
        XCTAssertEqual(g.activeDisaster?.step, .aftermath)
        XCTAssertTrue(g.disasterMove(.rebuild).ok)
        XCTAssertNil(g.activeDisaster)
        XCTAssertGreaterThan(g.buildings.first { $0.id == b.id }!.daysLeft, 0)

        // Ignored until bedtime: repaired slowly, and people notice.
        g.disaster = Disaster(kind: 1, buildingID: b.id, day: g.day)
        let r = g.endDay()
        XCTAssertTrue(r.lines.contains { $0.contains("Nobody took charge") })
        XCTAssertEqual(g.buildings.first { $0.id == b.id }!.daysLeft, Disasters.slowRepairDays)

        // Turned off in settings: none happen.
        var quiet = GameState(theme: .city, seed: 9)
        quiet.disastersOn = false
        quiet.stock.food = 99999
        for _ in 0..<200 { _ = quiet.endDay(); XCTAssertNil(quiet.disaster) }
    }

    func testHolidaysOnTheRealCalendar() {
        var g = GameState(theme: .city, seed: 3)
        g.stock.coins = 5000
        g.realMonth = 12; g.realDay = 17; g.realYear = 2026
        XCTAssertEqual(g.holidayToday, .winterHolidays)
        XCTAssertTrue(g.celebrate(.lightTree).ok)
        XCTAssertFalse(g.celebrate(.lightTree).ok, "once a year")
        XCTAssertTrue(g.celebrate(.giftsForAll).ok)
        XCTAssertFalse(g.celebrate(.fireworks).ok, "not New Year yet")
        g.realDay = 31
        XCTAssertEqual(g.holidayToday, .newYear)
        g.realMonth = 2; g.realDay = 14; g.realYear = 2027
        XCTAssertEqual(g.holidayToday, .valentine)
        g.realMonth = 7; g.realDay = 10
        XCTAssertNil(g.holidayToday)
        // In-game calendar: Halloween comes around in the fall.
        var h = GameState(theme: .haunted, seed: 3)
        h.day = 38
        XCTAssertEqual(h.holidayToday, .halloween)
    }

    func testPetLifeAndInsideBuildings() {
        var g = GameState(theme: .ocean, seed: 5)
        g.stock = Resources(coins: 500, food: 500, materials: 0)
        XCTAssertTrue(g.adoptPet(kind: 0, name: "Bubbles").ok)
        XCTAssertFalse(g.adoptPet(kind: 1, name: "Two").ok)
        XCTAssertEqual(g.petKind(g.pet!), "seal pup")
        XCTAssertTrue(g.feedPet().ok)
        XCTAssertFalse(g.feedPet().ok)
        XCTAssertTrue(g.walkPet().ok)
        XCTAssertNotNil(g.petInside(g.buildings[0]))
        let love = g.pet!.love
        for _ in 0..<3 { _ = g.endDay() }
        XCTAssertLessThan(g.pet!.love, love, "hungry pets get sad")
    }

    func testJobsThatFitHelpMore() {
        var g = GameState(theme: .city, seed: 8)
        g.stock = Resources(coins: 9000, food: 9000, materials: 9000)
        g.population = 60
        let school = g.addBuilding(.school, daysLeft: 0)
        let ids = g.people.map(\.id)
        g.change(ids[0]) { $0.role = "teacher" }
        g.change(ids[1]) { $0.role = "chef" }
        let base = g.effort(school, workers: 100)
        XCTAssertTrue(g.hire(ids[1], at: school.id).ok)
        let withChef = g.effort(school, workers: 100)
        _ = g.letGo(ids[1])
        let r = g.hire(ids[0], at: school.id)
        XCTAssertTrue(r.message.contains("perfect fit"))
        let withTeacher = g.effort(school, workers: 100)
        XCTAssertGreaterThan(withTeacher - base, (withChef - base) * 2.5)
    }

    func testRivalCanBeBeaten() {
        var g = GameState(theme: .city, seed: 11)
        g.stock = Resources(coins: 9000, food: 9000, materials: 9000)
        g.addBuilding(.market, daysLeft: 0)
        let r = g.people[1]
        g.rivalID = r.id
        g.rivalStrength = Rivals.strength
        XCTAssertEqual(g.rivalFactor(.market), Rivals.marketCut)
        XCTAssertEqual(g.rival()?.id, r.id, "the rival runs against you")
        XCTAssertNotNil(g.peaceCheck())
        for i in 0..<Rivals.strength {
            XCTAssertTrue(g.holdSale().ok, "sale \(i)")
            g.day += Rivals.saleCooldown
        }
        XCTAssertNil(g.rivalCitizen)
        XCTAssertTrue(g.has(AchievementID.rivalBeaten))
    }

    func testWeatherChangesTheTown() {
        var g = GameState(theme: .farm, seed: 12)
        g.stock.food = 99999
        g.weather = .windy
        let windy = g.economy().energyMade
        g.weather = .storm
        let stormy = g.economy().energyMade
        XCTAssertGreaterThan(windy, stormy)
        XCTAssertTrue(g.economy().happinessReasons.contains { $0.0.hasPrefix("Weather") })
        for _ in 0..<5 { _ = g.endDay() }
        XCTAssertNotNil(g.weather)
        XCTAssertNotNil(g.forecast)
        XCTAssertTrue(g.reports[0].summary.contains(Weathers.name(g.weather!, .farm).lowercased()))
        XCTAssertEqual(Weathers.sound(.rain, .ocean), "amb-weather-underwater")
    }

    func testDailyChallengeStreak() {
        var g = GameState(theme: .city, seed: 13)
        g.stock = Resources(coins: 9000, food: 9000, materials: 9000)
        _ = g.endDay()
        g.challenge = Challenge(kind: .talk, target: 2, day: g.day)
        XCTAssertFalse(g.challengeDone(g.challenge!))
        _ = g.talk(g.people[0].id)
        _ = g.talk(g.people[1].id)
        XCTAssertTrue(g.challengeDone(g.challenge!))
        let coins = g.stock.coins
        let r = g.endDay()
        XCTAssertTrue(r.lines.contains { $0.contains("Daily challenge done") })
        XCTAssertEqual(g.challengeStreak, 1)
        XCTAssertGreaterThan(g.stock.coins + 1000, coins)
        XCTAssertEqual(g.challenge?.day, g.day, "a new challenge every day")
    }

    func testNeighborTownVisitsTradesAndContests() {
        var g = GameState(theme: .space, seed: 14)
        g.stock = Resources(coins: 9000, food: 9000, materials: 9000)
        g.townLevel = 2
        g.population = 60
        _ = g.endDay()
        guard let n = g.neighbor else { return XCTFail("a neighbor appears at level 2") }
        XCTAssertTrue(Neighbors.names(.space).contains(n.name))
        XCTAssertTrue(g.neighborAct(.visit).ok)
        XCTAssertFalse(g.neighborAct(.gift).ok, "one a day")
        XCTAssertTrue(g.neighborTrade(0).ok)
        XCTAssertFalse(g.neighborTrade(1).ok)
        _ = g.holdContest()
        XCTAssertFalse(g.holdContest().ok, "contests are every 10 days")
        g.changeNeighbor { $0.relation = 90 }
        XCTAssertTrue(g.signPact().ok)
        XCTAssertTrue(g.has(AchievementID.sisterTowns))
    }

    func testNewspaperAndRadio() {
        var g = GameState(theme: .haunted, seed: 15)
        g.stock.food = 9999
        for _ in 0..<3 { _ = g.endDay() }
        let paper = g.newspaper()
        XCTAssertEqual(paper.first?.title, "Headline")
        XCTAssertTrue(paper.contains { $0.title == "Weather" })
        XCTAssertTrue(g.paperName.contains("Howler"))
        XCTAssertTrue(g.radioIntro().contains("Radio Spooky 13"))
    }

    func testHauntedVillageHasEverything() {
        let info = Themes.info(.haunted)
        for k in BuildingKind.allCases { XCTAssertFalse(info.building(k).name.isEmpty) }
        for v in VehicleKind.allCases { XCTAssertFalse(info.vehicle(v).name.isEmpty) }
        for role in info.residentRoles { XCTAssertFalse(Jobs.fits(role).isEmpty, role) }
        for t in ThemeID.allCases {
            for role in Themes.info(t).residentRoles { XCTAssertFalse(Jobs.fits(role).isEmpty, "\(t) \(role)") }
            XCTAssertEqual(Disasters.kinds(t).count, 2)
            XCTAssertEqual(Pets.kinds(t).count, 2)
        }
    }

    func testOldSaveWithoutNewThingsLoads() throws {
        let g = GameState(theme: .farm, seed: 1)
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(g)) as! [String: Any]
        for key in ["children", "pet", "weather", "neighbor", "challenge", "disaster", "holidaysDone", "realDay", "realYear"] { json.removeValue(forKey: key) }
        let data = try JSONSerialization.data(withJSONObject: json)
        var back = try JSONDecoder().decode(GameState.self, from: data)
        back.stock.food = 999
        _ = back.endDay()
        XCTAssertNotNil(back.weather)
    }

    func testBabyTakesNineMonthsWithNews() {
        var (g, partner) = coupleTown()
        g.partnerPleasOn = false
        g.missingYouOn = false
        XCTAssertTrue(g.talkAboutBaby().ok)
        XCTAssertEqual(Family.babyDays, 45)
        XCTAssertTrue(g.babyCountdown()?.contains("Month 1 of 9") == true)
        var news = 0
        for d in 0..<Family.babyDays {
            g.change(partner) { $0.friendship = 95 }
            let r = g.endDay()
            news += r.lines.filter { $0.hasPrefix("Baby news") }.count
            if d < Family.babyDays - 1 { XCTAssertTrue(g.kids.isEmpty, "no baby before nine months") }
        }
        XCTAssertEqual(news, 8, "one news line for each month along the way")
        XCTAssertEqual(g.kids.count, 1)
    }

    func testHungerGivesOneDayOfWarning() {
        var g = GameState(theme: .farm, seed: 3)
        g.buildings.removeAll { $0.kind == .foodMaker }
        g.stock.food = 0
        let pop = g.population
        let first = g.endDay()
        XCTAssertEqual(g.population >= pop, true, "nobody leaves on the first hungry day")
        XCTAssertTrue(first.lines.contains { $0.contains("will leave") })
        g.stock.food = 0
        let second = g.endDay()
        XCTAssertTrue(second.lines.contains { $0.contains("left to find food") })
    }

    func testCustomWorldNames() {
        var w = CustomWorld()
        w.name = "  Candy Kingdom "
        w.people = "gumdrops"
        w.coins = "sugar coins"
        w.buildings["foodMaker"] = "Cupcake Bakery"
        w.buildings["nonsense"] = "Nope"
        var g = GameState(theme: .farm, townName: "Sweetville", custom: w, seed: 5)
        XCTAssertEqual(g.info.name, "Candy Kingdom")
        XCTAssertEqual(g.info.people, "gumdrops")
        XCTAssertEqual(g.info.food, Themes.info(.farm).food, "empty keeps the starting world's name")
        XCTAssertEqual(g.info.building(.foodMaker).name, "Cupcake Bakery")
        XCTAssertTrue(g.buildings.contains { g.name(of: $0).hasPrefix("Cupcake Bakery") })
        XCTAssertNil(g.custom?.buildings["nonsense"])
        let data = try! JSONEncoder().encode(g)
        let back = try! JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(back.info.name, "Candy Kingdom")
        for _ in 0..<10 { _ = g.endDay() }
        XCTAssertTrue(g.renameWorld(CustomWorld()).ok)
        XCTAssertNil(g.custom)
        XCTAssertEqual(g.info.name, Themes.info(.farm).name)
    }

    func testTaxesAndBudget() {
        var g = GameState(theme: .city, seed: 9)
        for _ in 0..<5 { g.stock.food = 999; _ = g.endDay() }
        let normal = g.economy().taxes
        XCTAssertTrue(g.setTaxes(.high).ok)
        XCTAssertFalse(g.setTaxes(.high).ok)
        XCTAssertGreaterThan(g.economy().taxes, normal)
        XCTAssertTrue(g.economy().happinessReasons.contains { $0.0.contains("high") })
        XCTAssertTrue(g.setTaxes(.normal).ok)
        XCTAssertNil(g.taxes)
        let b = g.budget(g.economy())
        XCTAssertTrue(b.income.contains { $0.name.hasPrefix("Taxes") })
        XCTAssertFalse(g.powerList(g.economy()).makers.isEmpty)
        XCTAssertFalse(g.foodList(g.economy()).isEmpty)
    }

    func testMayorsHouse() {
        var (g, _) = coupleTown(.haunted)
        XCTAssertEqual(g.house.level, 1)
        XCTAssertFalse(g.roomOpen(.garden))
        XCTAssertFalse(g.buyHomeItem("flowers").ok, "garden needs a bigger house")
        XCTAssertTrue(g.buyHomeItem("cauldron").ok, "world special item")
        XCTAssertFalse(g.buyHomeItem("cauldron").ok, "only one")
        XCTAssertFalse(g.buyHomeItem("fishtank").ok, "other world's item")
        for _ in 1..<Home.maxLevel { XCTAssertTrue(g.upgradeHouse().ok) }
        XCTAssertFalse(g.upgradeHouse().ok)
        XCTAssertTrue(g.roomOpen(.office))
        for item in Home.items(.haunted) { _ = g.buyHomeItem(item.id) }
        XCTAssertGreaterThanOrEqual(g.coziness, 60)
        let guest = g.guestsYouCanInvite[0]
        let before = guest.friendship
        XCTAssertTrue(g.inviteOver(guest.id).ok)
        XCTAssertFalse(g.inviteOver(guest.id).ok, "once a day")
        XCTAssertGreaterThan(g.citizen(guest.id)!.friendship, before)
        XCTAssertFalse(g.guestsYouCanInvite.contains { $0.romance == .partner })
        _ = g.endDay()
        XCTAssertTrue(g.has(.dreamHome))
    }

    func testQuestsPlayThrough() {
        for theme in ThemeID.allCases {
            var g = GameState(theme: theme, seed: 21)
            g.stock = Resources(coins: 5000, food: 5000, materials: 5000)
            var finished = 0
            for _ in 0..<150 {
                if g.activeQuest != nil {
                    let pick = g.questStep!.choices.count - 1
                    XCTAssertTrue(g.chooseQuest(pick).ok)
                    if g.activeQuest == nil { finished += 1 }
                    continue
                }
                g.stock.food = 5000
                _ = g.endDay()
            }
            XCTAssertGreaterThanOrEqual(finished, 5, "\(theme) stories keep coming")
            XCTAssertTrue(g.has(.storyteller))
        }
        // Every story's text is filled in and every step leads somewhere real.
        for q in Quests.all {
            for s in q.steps {
                XCTAssertFalse(s.choices.isEmpty)
                for c in s.choices { if let n = c.next { XCTAssertTrue(q.steps.indices.contains(n), q.id) } }
            }
        }
        var g = GameState(theme: .city, seed: 2)
        g.quest = QuestProgress(id: "box", started: 1)
        g.stock = Resources()
        XCTAssertFalse(g.chooseQuest(1).ok, "can't pay for it")
        XCTAssertFalse(g.fillQuest(g.questStep!.text).contains("{"))
    }

    func testPhoneTexts() {
        var (g, partner) = coupleTown()
        g.partnerPleasOn = false
        g.missingYouOn = false
        var got = 0
        for _ in 0..<30 {
            g.change(partner) { $0.friendship = 95 }
            _ = g.endDay()
            got = max(got, g.texts.count)
            if let t = g.texts.first(where: \.needsAnswer) {
                XCTAssertTrue(g.answerText(t.id, 0).ok)
                XCTAssertFalse(g.answerText(t.id, 0).ok, "once")
            }
        }
        XCTAssertGreaterThan(got, 3)
        XCTAssertLessThanOrEqual(g.texts.count, Phone.maxTexts)
        g.markTextsRead()
        XCTAssertEqual(g.unreadTexts, 0)
        // Ignored texts sting, and texts can be switched off.
        var h = GameState(theme: .farm, seed: 8)
        h.phoneOn = false
        for _ in 0..<15 { h.stock.food = 999; _ = h.endDay() }
        XCTAssertTrue(h.texts.isEmpty)
    }

    func testCourtDay() {
        var g = GameState(theme: .ocean, seed: 12)
        g.stock = Resources(coins: 5000, food: 5000, materials: 5000)
        var judged = 0
        for _ in 0..<200 {
            if g.courtFile != nil {
                let c = g.courtCase!
                let before = g.citizen(c.plaintiff)!.friendship
                let r = Ruling.allCases[judged % 4]
                XCTAssertFalse(g.fillCase(g.courtFile!.claim).contains("{"))
                XCTAssertTrue(g.judge(r).ok)
                if r == .plaintiff { XCTAssertGreaterThan(g.citizen(c.plaintiff)!.friendship, before) }
                judged += 1
                XCTAssertNotNil(g.lastRuling)
                continue
            }
            g.stock.food = 5000
            _ = g.endDay()
        }
        XCTAssertGreaterThanOrEqual(judged, 5)
        XCTAssertTrue(g.has(.judge))
        XCTAssertFalse(g.judge(.dismiss).ok, "no case")
    }
}
