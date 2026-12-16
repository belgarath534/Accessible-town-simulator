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
}
