import Foundation

/// Going inside buildings: who is there, extra shifts, and residents you put to work.
enum Inside {
    static let maxShifts = 3
    /// How much each shift adds to what a building makes. Later shifts are a bit less productive.
    static let shiftStrength: [Double] = [1.0, 0.8, 0.6]
    /// Each named resident working somewhere adds this much, up to `maxStars` of them.
    static let starBonus = 0.05
    static let maxStars = 3

    static func shiftCost(_ kind: BuildingKind, toShift shift: Int) -> Resources {
        Resources(coins: (30 + Catalog.stats(kind).cost.coins / 4) * (shift - 1))
    }

    static func shiftName(_ n: Int) -> String {
        switch n {
        case 1: return tr("a day shift")
        case 2: return tr("day and evening shifts")
        default: return tr("shifts around the clock")
        }
    }
}

extension GameState {
    // MARK: - Shifts

    func shifts(_ b: Building) -> Int { min(Inside.maxShifts, max(1, b.shifts ?? 1)) }

    /// Workers one shift needs.
    func jobsPerShift(_ b: Building) -> Int {
        Int((Double(Catalog.stats(b.kind).jobs) * Catalog.sizeMultiplier(b.level)).rounded())
    }

    /// How hard a building is working, from 0 up to about 2.4 with three full shifts.
    func effort(_ b: Building, workers: Int) -> Double {
        let per = jobsPerShift(b)
        guard per > 0 else { return 1 }
        let filled = Double(workers) / Double(per)
        var total = 0.0
        for i in 0..<shifts(b) {
            total += min(1, max(0, filled - Double(i))) * Inside.shiftStrength[i]
        }
        // Named residents help; ones whose skills fit the job help three times as much.
        let bonus = staffNamed(b).prefix(Inside.maxStars).reduce(0.0) { $0 + (fitsJob($1, b.kind) ? Jobs.fitBonus : Inside.starBonus) }
        return total * (1 + bonus)
    }

    func shiftCost(_ b: Building) -> Resources {
        Inside.shiftCost(b.kind, toShift: shifts(b) + 1).scaled(law(.nightShifts) ? 0.5 : 1)
    }

    func shiftCheck(_ b: Building) -> String? {
        if jobsPerShift(b) == 0 { return tr("Nobody works here, so there are no shifts.") }
        if !b.isWorking { return tr("Finish building it first.") }
        if shifts(b) >= Inside.maxShifts { return tr("Already open around the clock.") }
        let cost = shiftCost(b)
        if !stock.covers(cost) { return tr("Need \(info.describe(stock.shortfall(for: cost))) more.") }
        return nil
    }

    mutating func addShift(_ id: Int) -> ActionResult {
        guard let i = buildings.firstIndex(where: { $0.id == id }) else { return ActionResult(ok: false, message: tr("That building is gone.")) }
        let b = buildings[i]
        if let problem = shiftCheck(b) { return ActionResult(ok: false, message: problem) }
        stock = stock - shiftCost(b)
        buildings[i].shifts = shifts(b) + 1
        let now = buildings[i]
        return ActionResult(ok: true, message: tr("\(name(of: b)) now runs \(Inside.shiftName(shifts(now))), with jobs for \(jobs(for: now)). It uses a bit more \(info.energy) and upkeep."))
    }

    mutating func removeShift(_ id: Int) -> ActionResult {
        guard let i = buildings.firstIndex(where: { $0.id == id }), shifts(buildings[i]) > 1 else {
            return ActionResult(ok: false, message: tr("It only has one shift."))
        }
        buildings[i].shifts = shifts(buildings[i]) - 1
        return ActionResult(ok: true, message: tr("\(name(of: buildings[i])) now runs \(Inside.shiftName(shifts(buildings[i])))."))
    }

    mutating func toggleHireFirst(_ id: Int) -> ActionResult {
        guard let i = buildings.firstIndex(where: { $0.id == id }) else { return ActionResult(ok: false, message: tr("That building is gone.")) }
        let on = !(buildings[i].hireFirst ?? false)
        buildings[i].hireFirst = on
        return ActionResult(ok: true, message: on ? tr("\(name(of: buildings[i])) now gets workers before other buildings.") : tr("\(name(of: buildings[i])) waits its turn for workers again."))
    }

    // MARK: - Named residents at work

    func workplace(_ c: Citizen) -> Building? {
        guard let w = c.workplace else { return nil }
        return buildings.first { $0.id == w }
    }

    func staffNamed(_ b: Building) -> [Citizen] { people.filter { $0.workplace == b.id } }

    func canHire(_ c: Citizen, at b: Building) -> String? {
        if jobsPerShift(b) == 0 { return tr("Nobody works at \(name(of: b)).") }
        if c.workplace == b.id { return tr("\(c.name) already works here.") }
        if staffNamed(b).count >= jobs(for: b) { return tr("Every job here is taken by residents you know.") }
        return nil
    }

    mutating func hire(_ citizenID: Int, at buildingID: Int) -> ActionResult {
        guard let c = citizen(citizenID), let b = buildings.first(where: { $0.id == buildingID }) else {
            return ActionResult(ok: false, message: tr("Something moved away."))
        }
        if let problem = canHire(c, at: b) { return ActionResult(ok: false, message: problem) }
        let firstJob = workplace(c) == nil
        change(citizenID) {
            $0.workplace = buildingID
            if firstJob { $0.friendship += 3 }
        }
        let fit = fitsJob(c, b.kind)
        let thanks = fit ? tr(" \(c.name): This is exactly what I'm good at! You won't regret it.")
            : firstJob ? tr(" \(c.name): A job? Thank you so much, mayor!") : tr(" \(c.name): A change of scene. Let's do this!")
        let help = fit ? tr("It's a perfect fit for a \(c.role), so it makes 15 percent more.") : tr("It helps it make 5 percent more.")
        return ActionResult(ok: true, message: tr("\(c.name) now works at \(name(of: b)). \(help)\(thanks)"))
    }

    mutating func letGo(_ citizenID: Int) -> ActionResult {
        guard let c = citizen(citizenID), let b = workplace(c) else { return ActionResult(ok: false, message: tr("They don't work anywhere you picked.")) }
        change(citizenID) { $0.workplace = nil }
        return ActionResult(ok: true, message: tr("\(c.name) no longer works at \(name(of: b)). They'll find something on their own."))
    }

    // MARK: - Who is inside today

    /// Places people visit in their free time.
    static let hangouts: Set<BuildingKind> = [.park, .market, .restaurant, .museum, .stadium, .clinic, .airport, .landmark, .school, .library, .hotel, .theater, .townHall]

    func visitors(_ b: Building) -> [Citizen] {
        guard Self.hangouts.contains(b.kind), b.isWorking else { return [] }
        let list = people.filter { c in
            c.workplace != b.id && (day &* 31 &+ c.id &* 17 &+ b.id &* 7) % 5 == 0
        }
        return Array(list.prefix(3))
    }

    func peopleInside(_ b: Building) -> [Citizen] { staffNamed(b) + visitors(b) }

    // MARK: - What it sounds like in there

    func ambience(_ b: Building) -> String {
        if !b.isWorking { return "amb-factory" }
        switch b.kind {
        case .house, .apartment: return "amb-home"
        case .foodMaker: return "amb-farm"
        case .materialMaker, .fireStation: return "amb-factory"
        case .energyMaker: return "amb-power"
        case .market: return "amb-market"
        case .park: return "amb-park"
        case .clinic: return "amb-clinic"
        case .school: return "amb-school"
        case .garage, .landmark: return "amb-street"
        case .restaurant: return "amb-restaurant"
        case .museum, .library: return "amb-quiet"
        case .stadium: return "amb-stadium"
        case .airport: return "amb-station"
        case .hotel: return "amb-hotel"
        case .theater: return "amb-theater"
        case .townHall: return "amb-hall"
        }
    }

    // MARK: - What it's like in there

    func scene(_ b: Building, _ e: Economy) -> String {
        let place = info.building(b.kind).name
        if !b.isWorking { return tr("Builders are still at work on the \(place). Hard hats only! Ready in \(days(b.daysLeft)).") }
        let workers = e.workers[b.id] ?? 0
        let out = e.output[b.id].map { info.describe($0) } ?? ""
        var text: String
        switch b.kind {
        case .house: text = tr("You step into the \(place). It's cozy, and you can hear \(info.people) chatting over dinner.")
        case .apartment: text = tr("The halls of the \(place) are busy. Doors open and close, and neighbors wave as you pass.")
        case .foodMaker: text = tr("Inside the \(place), \(workers) workers are hard at it. Fresh \(info.food) is stacked high.")
        case .materialMaker: text = tr("Tools clang inside the \(place). The crew of \(workers) is making \(info.materials).")
        case .energyMaker: text = tr("The \(place) hums with power. It makes \(e.outputEnergy[b.id] ?? 0) \(info.energy) today.")
        case .market: text = tr("Shoppers drift between the shelves of the \(place). The till keeps ringing.")
        case .park: text = tr("It's peaceful in the \(place). People relax, laugh and play.")
        case .clinic: text = tr("The \(place) is calm and clean. A nurse smiles and waves you in.")
        case .school: text = tr("Inside the \(place), pencils scratch and students whisper.") + (researching.map { tr(" The research team is working on \(Social.researchName($0.id, info)).") } ?? "")
        case .garage:
            let names = vehicles.prefix(4).map { $0.nickname }
            text = names.isEmpty ? tr("The \(place) is empty and echoey. Buy a vehicle to fill it.") : tr("In the \(place) you find \(names.joined(separator: ", ")), all parked in a row.")
        case .restaurant: text = tr("Plates clatter in the \(place), and something smells amazing.")
        case .museum: text = tr("Your footsteps echo through the quiet halls of the \(place).")
        case .stadium: text = tr("The crowd roars inside the \(place)! The home team is playing today.")
        case .airport: text = tr("Announcements echo through the \(place) as travelers hurry past.")
        case .library: text = tr("It's hushed inside the \(place). Pages turn, and someone is asleep on a book.")
        case .fireStation: text = tr("Inside the \(place), the crew is polishing gear and telling stories, ready to go.")
        case .hotel: text = tr("The lobby of the \(place) is busy. Guests check in with their bags and big smiles.")
        case .theater: text = tr("The lights dim in the \(place). The audience goes quiet as the show begins.")
        case .townHall:
            text = tr("Inside the \(place), people argue politely about the town's future.")
            if let v = vote { text += tr(" Posters everywhere say: Vote on \(Laws.name(v.law))!") }
        case .landmark: text = tr("You stand inside the \(place). The whole town is proud of it.")
        }
        if jobsPerShift(b) > 0 && workers == 0 { text += tr(" But nobody is working. Everyone has a job somewhere else.") }
        if !out.isEmpty && b.kind != .foodMaker && b.kind != .materialMaker { text += tr(" It brings in \(out) a day.") }
        if !out.isEmpty && (b.kind == .foodMaker || b.kind == .materialMaker) { text += tr(" About \(out) a day.") }
        return text
    }
}
