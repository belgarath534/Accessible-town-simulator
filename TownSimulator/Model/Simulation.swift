import Foundation

/// A forecast of one day, worked out from the town as it is right now.
struct Economy: Equatable {
    var housing = 0
    var jobs = 0
    var employed = 0
    var unemployed = 0
    var energyMade = 0
    var energyUsed = 0
    var made = Resources()          // from workplaces and vehicles
    var taxes = 0
    var upkeep = 0
    var foodEaten = 0
    var net = Resources()
    var happinessTarget = 50
    var happinessReasons: [(String, Int)] = []
    var workers: [Int: Int] = [:]   // building id -> workers
    var output: [Int: Resources] = [:]
    var outputEnergy: [Int: Int] = [:]
    var energyUseBy: [Int: Int] = [:]
    var schoolBonus = 0
    var haulBonus = 0

    var energyShort: Bool { energyUsed > energyMade }

    static func == (a: Economy, b: Economy) -> Bool {
        a.net == b.net && a.housing == b.housing && a.jobs == b.jobs && a.happinessTarget == b.happinessTarget
    }
}

struct ActionResult: Equatable {
    var ok: Bool
    var message: String
}

enum BuildCheck: Equatable {
    case ok
    case locked(level: Int)
    case noLand
    case onlyOne
    case missing(Resources)
    case noGarageSpace
}

extension GameState {
    // MARK: - The daily forecast

    func economy() -> Economy {
        var e = Economy()
        let working = buildings.filter { $0.isWorking }
        let happyFactor = 0.8 + happiness / 250.0

        for b in working {
            let s = Catalog.stats(b.kind)
            e.housing += Int((Double(s.housing) * Catalog.sizeMultiplier(b.level) * (has(.homes) ? 1.15 : 1)).rounded())
            e.jobs += jobs(for: b)
            let extra = shifts(b) - 1
            let use = Int((Double(s.energyUse) * Catalog.energyMultiplier(b.level) * (1 + 0.5 * Double(extra)) * Seasons.energyFactor(season) * Weathers.energyUseFactor(weather)).rounded(.up))
            e.energyUseBy[b.id] = use
            e.energyUsed += use
            e.upkeep += s.upkeep * b.level + max(1, s.upkeep) * b.level * extra
        }

        // Hand out workers: food and power first, so a small town does not starve in the dark.
        var free = population
        let priority: [BuildingKind] = [.foodMaker, .energyMaker, .clinic, .materialMaker, .market, .school, .restaurant, .museum, .stadium, .airport, .hotel, .theater, .library, .fireStation, .townHall]
        let first = working.filter { $0.hireFirst == true }
        for b in first {
            let take = min(free, jobs(for: b))
            e.workers[b.id] = take
            free -= take
        }
        for kind in priority {
            for b in working where b.kind == kind && b.hireFirst != true {
                let take = min(free, jobs(for: b))
                e.workers[b.id] = take
                free -= take
            }
        }
        e.employed = population - free
        e.unemployed = free

        func staff(_ b: Building) -> Double { effort(b, workers: e.workers[b.id] ?? 0) }

        for b in working {
            let s = Catalog.stats(b.kind)
            if s.energyMade > 0 {
                let made = Int((Double(s.energyMade) * Catalog.levelMultiplier(b.level) * staff(b) * (has(.power) ? 1.2 : 1) * Weathers.energyMadeFactor(weather)).rounded())
                e.outputEnergy[b.id] = made
                e.energyMade += made
            }
        }
        let energyFactor = e.energyUsed == 0 ? 1.0 : max(0.6, min(1.0, Double(e.energyMade) / Double(e.energyUsed)))

        e.schoolBonus = min(40, working.filter { $0.kind == .school }
            .reduce(0) { $0 + Int(Double(Catalog.stats($1.kind).productionBonus * $1.level) * staff($1)) })
        e.haulBonus = min(40, vehicles.reduce(0) { $0 + Catalog.stats($1.kind).haulBonus })

        for b in working {
            let s = Catalog.stats(b.kind)
            guard !s.makes.isZero else { continue }
            // Farms grow by daylight, so a power cut never makes people go hungry.
            let base = Catalog.levelMultiplier(b.level) * staff(b) * (b.kind == .foodMaker ? 1 : energyFactor) * (1 + Double(e.schoolBonus) / 100) * happyFactor
                * (law(.weekendFestivals) ? 0.9 : 1) * (law(.quietHours) && b.kind == .materialMaker ? 0.9 : 1)
            let haul = 1 + Double(e.haulBonus) / 100
            let out = Resources(coins: Int((Double(s.makes.coins) * base * (has(.trade) ? 1.15 : 1) * Weathers.coinFactor(weather, b.kind) * rivalFactor(b.kind)).rounded()),
                                food: Int((Double(s.makes.food) * base * haul * (has(.farming) ? 1.15 : 1) * Seasons.foodFactor(season) * Weathers.foodFactor(weather)).rounded()),
                                materials: Int((Double(s.makes.materials) * base * haul * (has(.materials) ? 1.15 : 1) * Seasons.materialsFactor(season)).rounded()))
            e.output[b.id] = out
            e.made = e.made + out
        }
        for v in vehicles {
            let s = Catalog.stats(v.kind)
            e.made.coins += Int((Double(s.coinsPerDay) * happyFactor).rounded())
            e.upkeep += s.upkeep
        }

        e.taxes = Int((Double(population) * happyFactor * (law(.highTaxes) ? 1.5 : 1) * taxRate.factor).rounded())
        if law(.freeHealth) { e.upkeep += population / 5 }
        if law(.petFriendly) { e.upkeep += 2 }
        e.foodEaten = population
        e.net = Resources(coins: e.made.coins + e.taxes - e.upkeep,
                          food: e.made.food - e.foodEaten,
                          materials: e.made.materials)

        // Happiness the town is heading toward, with the reasons, so they can be read out.
        var reasons: [(String, Int)] = [(tr("Base"), 55)]
        var points = 0.0
        for b in working {
            let s = Catalog.stats(b.kind)
            if s.happiness > 0 { points += Double(s.happiness) * Catalog.levelMultiplier(b.level) * staff(b) }
        }
        points += Double(vehicles.reduce(0) { $0 + Catalog.stats($1.kind).happiness })
        let fun = min(40, Int(points * 10 / Double(max(10, population))))
        if fun > 0 { reasons.append((tr("Parks, health and fun"), fun)) }
        if has(.joy) { reasons.append((tr("Research: Happy town"), 5)) }
        let lawMood: [(LawID, Int)] = [(.highTaxes, -6), (.freeHealth, 6), (.weekendFestivals, 8), (.petFriendly, 4),
                                       (.nightShifts, -2), (.quietHours, 3), (.buildAnywhere, -4), (.curfew, -5)]
        reasons.append(Seasons.mood(season))
        if let w = weather, Weathers.mood(w) != 0 { reasons.append((tr("Weather: \(Weathers.name(w, theme).lowercased())"), Weathers.mood(w))) }
        reasons.append(contentsOf: extraMoodReasons())
        for (l, h) in lawMood where law(l) { reasons.append((tr("Law: \(Laws.name(l))"), h)) }
        if taxRate != .normal { reasons.append((tr("Taxes are \(taxRate.word)"), taxRate.mood)) }
        if let p = partner, !holdsGrudge(p) { reasons.append((tr("You and \(p.name) make a lovely couple"), 3)) }
        if stock.food + e.net.food < 0 { reasons.append((tr("Not enough \(info.food)"), -20)) }
        if e.energyShort { reasons.append((tr("Not enough \(info.energy)"), -10)) }
        if population >= e.housing { reasons.append((tr("Every home is full"), -5)) }
        if e.unemployed > max(2, population / 4) { reasons.append((tr("Not enough jobs"), -5)) }
        for m in modifiers { reasons.append((m.text, m.happiness)) }
        e.happinessReasons = reasons
        e.happinessTarget = min(100, max(0, reasons.reduce(0) { $0 + $1.1 }))
        return e
    }

    func jobs(for b: Building) -> Int { jobsPerShift(b) * shifts(b) }

    // MARK: - Checks

    func check(_ kind: BuildingKind) -> BuildCheck {
        let s = Catalog.stats(kind)
        if townLevel < s.unlockLevel { return .locked(level: s.unlockLevel) }
        if s.onlyOne && buildings.contains(where: { $0.kind == kind }) { return .onlyOne }
        if buildings.count >= landLimit { return .noLand }
        if !stock.covers(s.cost) { return .missing(stock.shortfall(for: s.cost)) }
        return .ok
    }

    func check(_ kind: VehicleKind) -> BuildCheck {
        let s = Catalog.stats(kind)
        if townLevel < s.unlockLevel { return .locked(level: s.unlockLevel) }
        if vehicles.count >= garageSlots { return .noGarageSpace }
        if !stock.covers(s.cost) { return .missing(stock.shortfall(for: s.cost)) }
        return .ok
    }

    func explain(_ c: BuildCheck) -> String {
        switch c {
        case .ok: return tr("Ready to build.")
        case .locked(let level): return tr("Unlocks when your town becomes a \(info.levelName(level)).")
        case .noLand: return tr("No free land. Buy more land in the Town Hall, under Build, grow to the next level, or tear something down.")
        case .onlyOne: return tr("You can only build one.")
        case .missing(let r): return tr("Need \(info.describe(r)) more.")
        case .noGarageSpace: return tr("No free \(info.garageWord). Build or upgrade a \(info.building(.garage).name).")
        }
    }

    // MARK: - Actions

    mutating func buyLand() -> ActionResult {
        let cost = nextLandCost
        guard stock.covers(cost) else {
            return ActionResult(ok: false, message: tr("More land costs \(info.describe(cost)). Need \(info.describe(stock.shortfall(for: cost))) more."))
        }
        stock = stock - cost
        landPurchases = landBought + 1
        return ActionResult(ok: true, message: tr("Bought land for \(Catalog.plotsPerPurchase) more buildings. Land: \(buildings.count) of \(landLimit) used. Next purchase costs \(info.describe(nextLandCost))."))
    }

    mutating func build(_ kind: BuildingKind) -> ActionResult {
        let c = check(kind)
        guard c == .ok else { return ActionResult(ok: false, message: explain(c)) }
        let s = Catalog.stats(kind)
        stock = stock - s.cost
        let b = addBuilding(kind, daysLeft: buildDays(s.days))
        noteStarted()
        return ActionResult(ok: true, message: tr("Started building \(name(of: b)). Ready in \(days(b.daysLeft)). Find it in Your buildings, in the Town Hall."))
    }

    func upgradeCheck(_ b: Building) -> BuildCheck? {
        let s = Catalog.stats(b.kind)
        guard b.daysLeft == 0, b.level < s.maxLevel else { return nil }
        let cost = Catalog.upgradeCost(b.kind, toLevel: b.level + 1)
        return stock.covers(cost) ? .ok : .missing(stock.shortfall(for: cost))
    }

    mutating func upgrade(_ id: Int) -> ActionResult {
        guard let i = buildings.firstIndex(where: { $0.id == id }) else { return ActionResult(ok: false, message: tr("That building is gone.")) }
        let b = buildings[i]
        guard let c = upgradeCheck(b) else {
            return ActionResult(ok: false, message: b.isBusy ? tr("Workers are already busy on \(name(of: b)).") : tr("\(name(of: b)) is already at the top level."))
        }
        guard c == .ok else { return ActionResult(ok: false, message: explain(c)) }
        stock = stock - Catalog.upgradeCost(b.kind, toLevel: b.level + 1)
        buildings[i].upgrading = true
        buildings[i].daysLeft = buildDays(Catalog.stats(b.kind).days)
        noteStarted()
        return ActionResult(ok: true, message: tr("Upgrading \(name(of: b)) to level \(b.level + 1). It keeps working meanwhile. Ready in \(days(buildings[i].daysLeft))."))
    }

    /// Stops a new building or an upgrade and gives back everything it cost.
    mutating func cancel(_ id: Int) -> ActionResult {
        guard let i = buildings.firstIndex(where: { $0.id == id }), buildings[i].isBusy else {
            return ActionResult(ok: false, message: tr("Nothing is being built there."))
        }
        let b = buildings[i]
        if b.upgrading {
            let refund = Catalog.upgradeCost(b.kind, toLevel: b.level + 1)
            stock = stock + refund
            buildings[i].upgrading = false
            buildings[i].daysLeft = 0
            return ActionResult(ok: true, message: tr("Stopped upgrading \(name(of: b)). Got back \(info.describe(refund))."))
        }
        let refund = Catalog.stats(b.kind).cost
        stock = stock + refund
        buildings.remove(at: i)
        return ActionResult(ok: true, message: tr("Cancelled \(name(of: b)). Got back \(info.describe(refund))."))
    }

    mutating func demolish(_ id: Int) -> ActionResult {
        guard let i = buildings.firstIndex(where: { $0.id == id }) else { return ActionResult(ok: false, message: tr("That building is gone.")) }
        let b = buildings[i]
        if b.kind == .landmark && b.isWorking { return ActionResult(ok: false, message: tr("Nobody would dare tear that down.")) }
        if b.kind == .garage && b.isWorking {
            let after = garageSlots - Catalog.stats(.garage).garageSlots * b.level
            if vehicles.count > after { return ActionResult(ok: false, message: tr("Sell some vehicles first, they are parked in there.")) }
        }
        let refund = Resources(materials: Catalog.stats(b.kind).cost.materials / 2)
        stock = stock + refund
        buildings.remove(at: i)
        return ActionResult(ok: true, message: tr("Tore down \(name(of: b)). Got back \(info.describe(refund))."))
    }

    mutating func buy(_ kind: VehicleKind) -> ActionResult {
        let c = check(kind)
        guard c == .ok else { return ActionResult(ok: false, message: explain(c)) }
        stock = stock - Catalog.stats(kind).cost
        let used = Set(vehicles.map(\.nickname))
        let names = info.vehicleNicknames
        let nickname = names.first { !used.contains($0) } ?? "\(names[vehicles.count % names.count]) \(vehicles.count + 1)"
        let v = Vehicle(id: nextID, kind: kind, nickname: nickname)
        nextID += 1
        vehicles.append(v)
        var message = tr("\(name(of: v)) is ready to go!")
        if let done = completeRequestIfMet() { message += " " + done }
        return ActionResult(ok: true, message: message)
    }

    mutating func sell(_ id: Int) -> ActionResult {
        guard let i = vehicles.firstIndex(where: { $0.id == id }) else { return ActionResult(ok: false, message: tr("That vehicle is gone.")) }
        let v = vehicles.remove(at: i)
        let refund = Resources(coins: Catalog.stats(v.kind).cost.coins / 2)
        stock = stock + refund
        return ActionResult(ok: true, message: tr("Sold \(name(of: v)) for \(info.describe(refund))."))
    }

    // MARK: - Ending the day

    mutating func endDay() -> DayReport {
        // A party still going at bedtime wraps up on its own.
        let partyLines = party == nil ? [] : [endParty().message]
        let before = (stock: stock, population: population)
        let e = economy()
        var report = DayReport(day: day + 1, summary: "", lines: partyLines)

        stock = stock + e.net
        if stock.coins < 0 {
            report.lines.append(tr("Not enough \(info.coins) to pay for upkeep."))
            stock.coins = 0
        }
        var shortage = 0
        if stock.food < 0 {
            shortage = -stock.food
            stock.food = 0
            report.lines.append(tr("There was not enough \(info.food). Some \(info.people) went hungry."))
            report.badNews = true
        }
        if e.energyShort {
            report.lines.append(tr("Not enough \(info.energy): buildings worked slower. Used \(e.energyUsed), made \(e.energyMade)."))
        }

        // Construction moves forward.
        for i in buildings.indices where buildings[i].daysLeft > 0 {
            buildings[i].daysLeft -= 1
            guard buildings[i].daysLeft == 0 else { continue }
            report.finishedSomething = true
            if buildings[i].upgrading {
                buildings[i].upgrading = false
                buildings[i].level += 1
                report.lines.append(tr("\(name(of: buildings[i])) is now level \(buildings[i].level)."))
            } else if buildings[i].kind == .landmark {
                landmarkBuilt = true
                report.won = true
                report.lines.append(tr("The \(info.building(.landmark).name) is finished! Everyone in \(townName) is cheering. You won! You can keep playing as long as you like."))
            } else {
                report.lines.append(tr("\(name(of: buildings[i])) is finished."))
            }
        }

        // Happiness drifts toward where the town is heading.
        var target = Double(e.happinessTarget)
        if shortage > 0 { target = min(target, 30) }
        let step = max(-6, min(5, target - happiness))
        happiness = min(100, max(0, happiness + step))

        // People come and go.
        let homes = economy().housing
        if shortage > 0 {
            hungryDays = (hungryDays ?? 0) + 1
            if (hungryDays ?? 0) < 2 {
                report.lines.append(tr("Everyone is hungry. If there is still not enough \(info.food) tomorrow, some \(info.people) will leave. Build or upgrade a \(info.building(.foodMaker).name), or hire more workers there."))
            } else {
                let leaving = min(population - 2, 1 + shortage / 5)
                if leaving > 0 {
                    population -= leaving
                    report.lines.append(tr("\(leaving) \(leaving == 1 ? tr("person") : info.people) left to find food."))
                }
            }
        } else if happiness < 30 {
            let leaving = min(population - 2, max(1, population / 20))
            if leaving > 0 {
                population -= leaving
                report.lines.append(tr("\(info.people.capitalized) are unhappy. \(leaving) moved away."))
                report.badNews = true
            }
        } else if homes > population && happiness >= 45 && stock.food > 0 {
            let arrive = min(homes - population, 1 + Int(Double(population) * 0.06 * happiness / 60))
            population += arrive
            report.lines.append(arrive == 1 ? tr("1 new \(singular(info.people)) moved in.") : tr("\(arrive) new \(info.people) moved in."))
        } else if homes <= population && happiness >= 45 {
            report.lines.append(tr("People want to move here, but every home is full."))
        }

        if shortage == 0 { hungryDays = nil }

        // Moods fade.
        for i in modifiers.indices { modifiers[i].daysLeft -= 1 }
        modifiers.removeAll { $0.daysLeft <= 0 }

        rollEvent(into: &report)
        checkLevelUp(into: &report)
        socialDay(into: &report)
        if let done = completeRequestIfMet() {
            report.lines.append(done)
            report.goodNews = true
        }
        newRequestIfDue(into: &report)

        day += 1
        lowSupplyWarnings(into: &report)
        let change = stock - before.stock
        var summary = tr("Day \(day), \(season.name.lowercased())") + (weatherName.map { ", \($0.lowercased())." } ?? ".")
        summary += " \(stock.coins) \(info.coins)\(trend(change.coins))."
        summary += " \(stock.food) \(info.food)\(trend(change.food))."
        summary += " \(stock.materials) \(info.materials)\(trend(change.materials))."
        let popChange = population - before.population
        summary += tr(" \(population) \(info.people)\(popChange == 0 ? "" : popChange > 0 ? tr(", up \(popChange)") : tr(", down \(-popChange)")).")
        report.summary = summary
        let new = checkAchievements()
        if !new.isEmpty { report.lines.append(GameState.announce(new)); report.goodNews = true }
        if report.lines.isEmpty { report.lines.append(tr("A quiet day in \(townName).")) }
        reports.insert(report, at: 0)
        if reports.count > 15 { reports.removeLast(reports.count - 15) }
        return report
    }

    private func trend(_ n: Int) -> String { n == 0 ? "" : n > 0 ? tr(", up \(n)") : tr(", down \(-n)") }

    /// A builder vehicle saves a day.
    func buildDays(_ n: Int) -> Int {
        vehicles.contains(where: { Catalog.stats($0.kind).buildsFaster }) ? max(1, n - 1) : n
    }

    func days(_ n: Int) -> String { n == 1 ? tr("1 day") : tr("\(n) days") }

    func singular(_ word: String) -> String {
        if Loc.language == .turkish {
            if word.hasSuffix("lar") || word.hasSuffix("ler") { return String(word.dropLast(3)) }
            return word
        }
        if Loc.language != .english {
            // Portuguese plurals: aldeões, mergulhadores, colonos.
            if word.hasSuffix("ões") || word.hasSuffix("ães") { return String(word.dropLast(3)) + "ão" }
            if word.hasSuffix("res") || word.hasSuffix("zes") || word.hasSuffix("ses") { return String(word.dropLast(2)) }
        }
        return word.hasSuffix("s") ? String(word.dropLast()) : word
    }

    private mutating func rollEvent(into report: inout DayReport) {
        guard day >= 3, roll() < 0.18 else { return }
        let hasClinic = finishedCount(.clinic) > 0
        var badChance = day < 6 ? 0.0 : (hasClinic ? 0.15 : 0.3)
        // Fire stations and rescue vehicles keep bad surprises away.
        if finishedCount(.fireStation) > 0 { badChance *= 0.6 }
        if law(.curfew) { badChance *= 0.5 }
        if law(.freeHealth) { badChance *= 0.85 }
        if vehicles.contains(where: { Catalog.stats($0.kind).protects }) { badChance *= 0.75 }
        let bad = roll() < badChance
        let pool = bad ? info.badEvents : info.goodEvents
        let event = pool[Int(roll() * Double(pool.count)) % pool.count]
        switch event.effect {
        case .resources(let r):
            stock = stock + r
            stock = Resources(coins: max(0, stock.coins), food: max(0, stock.food), materials: max(0, stock.materials))
            report.lines.append("\(event.text) \(info.describe(r, signed: true)).")
        case .happiness(let h, let d):
            modifiers.append(Modifier(text: event.text, happiness: h, daysLeft: d))
            report.lines.append(tr("\(event.text) Happiness \(h > 0 ? tr("up") : tr("down")) for \(days(d))."))
        case .newcomers(let n):
            let room = economy().housing - population
            if room > 0 {
                let arrive = min(n, room)
                population += arrive
                report.lines.append(tr("\(event.text) \(arrive) new \(info.people)."))
            } else {
                report.lines.append(tr("Some travelers wanted to stay, but every home was full."))
            }
        }
        if bad { report.badNews = true } else { report.goodNews = true }
    }

    private mutating func checkLevelUp(into report: inout DayReport) {
        while let need = nextLevelPopulation, population >= need {
            townLevel += 1
            let bonus = Resources(coins: 100 * townLevel, materials: 25 * townLevel)
            stock = stock + bonus
            report.levelUp = true
            var line = tr("\(townName) is now a \(levelName)! Gift from the \(info.people): \(info.describe(bonus)). Room for 6 more buildings.")
            let unlocked = BuildingKind.allCases.filter { Catalog.stats($0).unlockLevel == townLevel }.map { info.building($0).name }
                + VehicleKind.allCases.filter { Catalog.stats($0).unlockLevel == townLevel }.map { info.vehicle($0).name }
            if !unlocked.isEmpty { line += tr(" New to build: \(unlocked.joined(separator: ", ")).") }
            report.lines.append(line)
        }
    }

    // MARK: - Requests from residents

    func describe(_ r: ResidentRequest) -> String {
        tr("\(r.resident) the \(r.role) asks: \(goalText(r.goal)) Reward: \(info.describe(r.reward)).")
    }

    func goalText(_ g: RequestGoal) -> String {
        switch g {
        case .build(let k, _): return tr("could we build another \(info.building(k).name), or upgrade one?")
        case .population(let n): return tr("could we grow to \(n) \(info.people)?")
        case .foodStock(let n): return tr("could we save up \(n) \(info.food)?")
        case .vehicle(let k, _): return tr("could we get a \(info.vehicle(k).name)?")
        }
    }

    /// Every finished level of one kind of building, added up. A new building or an upgrade both raise it.
    func levelTotal(_ kind: BuildingKind) -> Int {
        buildings.filter { $0.kind == kind && $0.isWorking }.reduce(0) { $0 + $1.level }
    }

    func requestMet(_ r: ResidentRequest) -> Bool {
        switch r.goal {
        case .build(let k, let base): return levelTotal(k) > base
        case .population(let n): return population >= n
        case .foodStock(let n): return stock.food >= n
        case .vehicle(let k, let base): return vehicles.filter { $0.kind == k }.count > base
        }
    }

    mutating func completeRequestIfMet() -> String? {
        guard let r = request, requestMet(r) else { return nil }
        stock = stock + r.reward
        modifiers.append(Modifier(text: tr("\(r.resident) is grateful"), happiness: 4, daysLeft: 5))
        if let id = r.citizenID, var list = citizens, let i = list.firstIndex(where: { $0.id == id }) {
            list[i].friendship = min(100, list[i].friendship + 15)
            citizens = list
        }
        request = nil
        requestsDone += 1
        daysUntilRequest = 2 + Int(roll() * 3)
        return tr("Request done! \(r.resident) thanks you and gives \(info.describe(r.reward)).")
    }

    private mutating func newRequestIfDue(into report: inout DayReport) {
        guard request == nil else { return }
        daysUntilRequest -= 1
        guard daysUntilRequest <= 0 else { return }
        var goals: [RequestGoal] = []
        for k in BuildingKind.allCases where k != .landmark && townLevel >= Catalog.stats(k).unlockLevel {
            goals.append(.build(k, baseline: levelTotal(k)))
        }
        goals.append(.population(population + 4 + townLevel * 3))
        goals.append(.foodStock(max(40, stock.food + 25)))
        if garageSlots > vehicles.count || finishedCount(.garage) > 0 {
            for k in VehicleKind.allCases where townLevel >= Catalog.stats(k).unlockLevel {
                goals.append(.vehicle(k, baseline: vehicles.filter { $0.kind == k }.count))
            }
        }
        let goal = goals[Int(roll() * Double(goals.count)) % goals.count]
        let names = info.residentNames, roles = info.residentRoles
        let reward = Resources(coins: 60 + 30 * townLevel, materials: roll() < 0.5 ? 20 + 10 * townLevel : 0)
        var r = ResidentRequest(resident: names[Int(roll() * Double(names.count)) % names.count],
                                role: roles[Int(roll() * Double(roles.count)) % roles.count],
                                goal: goal, reward: reward)
        if let asker = people.randomElementSeeded(&self) {
            r.resident = asker.name
            r.role = asker.role
            r.citizenID = asker.id
        }
        request = r
        report.lines.append(tr("New request. \(describe(r))"))
    }

    // MARK: - Words for the screen reader

    func status(of b: Building, _ e: Economy) -> String {
        let s = Catalog.stats(b.kind)
        var parts: [String] = []
        if !b.isWorking {
            return tr("Under construction, \(days(b.daysLeft)) left.")
        }
        parts.append(tr("Level \(b.level)"))
        if b.upgrading { parts.append(tr("upgrading, \(days(b.daysLeft)) left")) }
        let j = jobs(for: b)
        if j > 0 { parts.append(tr("\(e.workers[b.id] ?? 0) of \(j) workers") + (shifts(b) > 1 ? tr(", \(shifts(b)) shifts") : "")) }
        if s.housing > 0 { parts.append(tr("homes for \(Int((Double(s.housing) * Catalog.sizeMultiplier(b.level)).rounded()))")) }
        if let out = e.output[b.id], !out.isZero { parts.append(tr("makes \(info.describe(out)) a day")) }
        if let en = e.outputEnergy[b.id] { parts.append(tr("makes \(en) \(info.energy)")) }
        if s.happiness > 0 { parts.append(tr("raises happiness")) }
        if s.productionBonus > 0 { parts.append(tr("all workplaces make \(s.productionBonus * b.level) percent more")) }
        if s.garageSlots > 0 { parts.append(tr("room for \(s.garageSlots * b.level) vehicles")) }
        return parts.joined(separator: ", ") + "."
    }

    func happinessWord(_ h: Double) -> String {
        switch h {
        case ..<25: return tr("miserable")
        case ..<40: return tr("unhappy")
        case ..<55: return tr("okay")
        case ..<70: return tr("happy")
        case ..<85: return tr("very happy")
        default: return tr("overjoyed")
        }
    }
}

extension GameState {
    /// A heads-up a few days before food runs out or power falls short, so there is time to act.
    mutating func lowSupplyWarnings(into report: inout DayReport) {
        let e = economy()
        if e.net.food < 0 && stock.food > 0 {
            let daysLeft = stock.food / -e.net.food
            if daysLeft <= 3 {
                report.lines.append(tr("Heads up: \(info.food) runs out in about \(days(max(1, daysLeft))). Your town eats \(e.foodEaten) a day and makes \(e.made.food). Build or upgrade a \(info.building(.foodMaker).name)."))
            }
        }
        if e.energyShort {
            report.lines.append(tr("Tip: each \(info.building(.energyMaker).name) makes about \(Catalog.stats(.energyMaker).energyMade) \(info.energy), and more when you upgrade it. You need \(e.energyUsed - e.energyMade) more."))
        }
    }
}
