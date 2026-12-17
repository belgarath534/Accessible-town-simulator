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
        XCTAssertFalse(g.propose(.petFriendly).ok, "needs a town hall")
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
