import Foundation

// MARK: - Holidays, on the real calendar (or the game's own year)

enum Holiday: String, Codable, CaseIterable {
    case newYear, valentine, aprilFools, midsummer, halloween, harvestFeast, winterHolidays

    var name: String {
        switch self {
        case .newYear: return tr("New Year")
        case .valentine: return tr("Valentine's Day")
        case .aprilFools: return tr("April Fools' Day")
        case .midsummer: return tr("Midsummer")
        case .halloween: return tr("Halloween")
        case .harvestFeast: return tr("Harvest Feast")
        case .winterHolidays: return tr("The winter holidays")
        }
    }

    /// Real dates: (month, first day, last day). New Year wraps around.
    func onDate(month: Int, day: Int) -> Bool {
        switch self {
        case .newYear: return (month == 12 && day == 31) || (month == 1 && day <= 2)
        case .valentine: return month == 2 && (12...14).contains(day)
        case .aprilFools: return month == 4 && day == 1
        case .midsummer: return month == 6 && (20...22).contains(day)
        case .halloween: return month == 10 && (28...31).contains(day)
        case .harvestFeast: return month == 11 && (22...28).contains(day)
        case .winterHolidays: return month == 12 && (15...26).contains(day)
        }
    }

    /// The game's own year is 60 days: spring, summer, fall and winter, 15 days each.
    func onGameDay(_ d: Int) -> Bool {
        switch self {
        case .aprilFools: return d == 2
        case .midsummer: return (22...23).contains(d)
        case .halloween: return (38...40).contains(d)
        case .harvestFeast: return (43...45).contains(d)
        case .winterHolidays: return (46...53).contains(d)
        case .valentine: return (56...57).contains(d)
        case .newYear: return d >= 59
        }
    }
}

enum HolidayAction: String, CaseIterable, Identifiable {
    case fireworks, valentineDate, valentineCards, prank, bonfire, costumeParty, feast, lightTree, giftsForAll
    var id: String { rawValue }
}

extension GameState {
    /// Day 1 to 60 of the game's own year.
    var gameDayOfYear: Int { (day - 1) % 60 + 1 }

    var holidayYear: Int { realYear ?? ((day - 1) / 60 + 1) }

    var holidayToday: Holiday? { holiday(onDay: day) }

    func holiday(onDay d: Int) -> Holiday? {
        if let m = realMonth, let rd = realDay {
            // The real calendar doesn't move with game days, so only "today" makes sense.
            return Holiday.allCases.first { $0.onDate(month: m, day: rd) }
        }
        let doy = (d - 1) % 60 + 1
        return Holiday.allCases.first { $0.onGameDay(doy) }
    }

    func holidayActions(_ h: Holiday) -> [HolidayAction] {
        switch h {
        case .newYear: return [.fireworks]
        case .valentine: return people.contains { $0.romance != .none } ? [.valentineDate] : [.valentineCards]
        case .aprilFools: return [.prank]
        case .midsummer: return [.bonfire]
        case .halloween: return [.costumeParty]
        case .harvestFeast: return [.feast]
        case .winterHolidays: return [.lightTree, .giftsForAll]
        }
    }

    private func doneKey(_ a: HolidayAction) -> String { "\(a.rawValue)-\(holidayYear)" }

    func holidayDone(_ a: HolidayAction) -> Bool { (holidaysDone ?? []).contains(doneKey(a)) }

    var giftsForAllCost: Int { 4 * people.count + 10 * kids.count }

    func holidayCost(_ a: HolidayAction) -> Resources {
        switch a {
        case .fireworks: return Resources(coins: 60)
        case .valentineDate: return Resources(coins: Social.dateCost)
        case .valentineCards: return Resources(coins: 10)
        case .prank: return Resources()
        case .bonfire: return Resources(coins: 40)
        case .costumeParty: return Resources(coins: 50)
        case .feast: return Resources(food: 40)
        case .lightTree: return Resources(coins: 40)
        case .giftsForAll: return Resources(coins: giftsForAllCost)
        }
    }

    func holidayLabel(_ a: HolidayAction) -> String {
        let cost = holidayCost(a)
        let price = cost.isZero ? "" : ", \(info.describe(cost))"
        switch a {
        case .fireworks: return tr("Set off New Year fireworks\(price)")
        case .valentineDate: return tr("A Valentine's date with \(people.first { $0.romance != .none }?.name ?? tr("your love"))\(price)")
        case .valentineCards: return tr("Send Valentine cards to your friends\(price)")
        case .prank: return tr("Pull a harmless prank on the whole town")
        case .bonfire: return tr("Light the midsummer bonfire\(price)")
        case .costumeParty: return tr("Throw a costume party, with trick-or-treating\(price)")
        case .feast: return tr("Host the town harvest feast\(price)")
        case .lightTree: return tr("Light up the town holiday tree\(price)")
        case .giftsForAll: return tr("Give presents to everyone you know\(price)")
        }
    }

    mutating func celebrate(_ a: HolidayAction) -> ActionResult {
        let today = day
        guard let h = holidayToday, holidayActions(h).contains(a) else { return ActionResult(ok: false, message: tr("That's not today.")) }
        if holidayDone(a) { return ActionResult(ok: false, message: tr("You already did that this year.")) }
        let cost = holidayCost(a)
        guard stock.covers(cost) else { return ActionResult(ok: false, message: tr("Need \(info.describe(stock.shortfall(for: cost))) more.")) }
        stock = stock - cost
        holidaysDone = (holidaysDone ?? []) + [doneKey(a)]
        holidaysCelebrated = (holidaysCelebrated ?? 0) + 1
        if (holidaysCelebrated ?? 0) >= 3 { grant(.holidaySpirit) }
        func everyone(_ n: Int) {
            if var list = citizens { for i in list.indices { list[i].friendship = min(100, list[i].friendship + n) }; citizens = list }
        }
        switch a {
        case .fireworks:
            modifiers.append(Modifier(text: tr("New Year fireworks"), happiness: 10, daysLeft: 3))
            everyone(2)
            var line = tr("Three, two, one... Happy New Year, \(townName)! The sky fills with color, and everyone cheers.")
            if let p = partner {
                change(p.id) { $0.friendship += 6; $0.lastHangout = today }
                line += tr(" At midnight, \(p.name) pulls you close. Best way to start a year.")
            }
            return ActionResult(ok: true, message: line)
        case .valentineDate:
            guard let love = people.first(where: { $0.romance != .none }) else { return ActionResult(ok: false, message: tr("No one to take out.")) }
            change(love.id) { $0.friendship += 15; $0.dates += 1; $0.lastDate = today; $0.lastHangout = today }
            let place = info.building(favoritePlace(love)).name
            return ActionResult(ok: true, message: tr("You surprise \(love.name) with a candlelit dinner at the \(place), with flowers on the table. \(love.name): \"You remembered my favorite place. I love you.\""))
        case .valentineCards:
            let friends = people.filter { $0.friendship >= 40 }
            for f in friends { change(f.id) { $0.friendship += 3 } }
            return ActionResult(ok: true, message: tr("You hand out \(friends.count) Valentine cards. Lots of smiles all over town. Someone even sent one back!"))
        case .prank:
            modifiers.append(Modifier(text: tr("April Fools' laughs"), happiness: 4, daysLeft: 2))
            let pranks = [tr("You announce the \(info.building(.landmark).name) will be painted pink. Half the town believes you. April Fools!"),
                          tr("You swap every sign in town. People get lost and laugh about it all day. April Fools!"),
                          tr("You declare a new law: everyone must walk backwards. Nobody does. Everybody laughs. April Fools!")]
            return ActionResult(ok: true, message: pranks[(day + people.count) % pranks.count])
        case .bonfire:
            modifiers.append(Modifier(text: tr("Midsummer bonfire"), happiness: 8, daysLeft: 3))
            everyone(1)
            return ActionResult(ok: true, message: tr("The midsummer bonfire crackles until morning. Music, dancing, and the longest day of the year."))
        case .costumeParty:
            let spooky = theme == .haunted
            modifiers.append(Modifier(text: tr("Halloween party"), happiness: spooky ? 15 : 10, daysLeft: 3))
            everyone(2)
            for k in kids { changeKid(k.id) { $0.bond += 10 } }
            var line = spooky ? tr("It's the biggest night of the year in \(townName)! Even the ghosts dress up. As other ghosts.") : tr("Costumes everywhere! A pirate, three witches and someone dressed as the mayor.")
            if !kids.isEmpty { line += " " + kids.map(\.name).joined(separator: tr(" and ")) + tr(" come home with bags full of candy.") }
            return ActionResult(ok: true, message: line)
        case .feast:
            modifiers.append(Modifier(text: tr("Harvest feast"), happiness: 8, daysLeft: 3))
            everyone(3)
            return ActionResult(ok: true, message: tr("Long tables fill the street and everyone brings a dish. The whole town eats together. Everyone feels thankful."))
        case .lightTree:
            modifiers.append(Modifier(text: tr("The holiday tree"), happiness: 8, daysLeft: 4))
            everyone(1)
            return ActionResult(ok: true, message: tr("You flip the switch and the giant tree lights up! Everyone gasps, then sings. \(townName) is glowing."))
        case .giftsForAll:
            everyone(4)
            if let p = partner { change(p.id) { $0.friendship += 8 } }
            for k in kids { changeKid(k.id) { $0.bond += 10 } }
            var line = tr("You give presents to all \(people.count) people you know. Thank-you notes pile up at your door.")
            if let p = partner { line += tr(" \(p.name) gave you something too: a little snow globe of \(townName).") }
            if !kids.isEmpty { line += tr(" The kids tear the paper off in two seconds flat.") }
            return ActionResult(ok: true, message: line)
        }
    }

    /// What residents say on a holiday.
    func holidayLine(_ h: Holiday, _ c: Citizen) -> String {
        switch h {
        case .newYear: return tr("Happy New Year! My resolution? Visit the \(info.building(favoritePlace(c)).name) more.")
        case .valentine: return c.romance != .none ? tr("Happy Valentine's Day, my love.") : tr("Happy Valentine's Day! Got a special someone?")
        case .aprilFools: return [tr("Mayor! The \(info.building(.landmark).name) just floated away! ...April Fools!"), tr("Did you know the town is moving to the moon tomorrow? April Fools!"), tr("Your shoe's untied. April Fools!")][(day + c.id) % 3]
        case .midsummer: return tr("The longest day of the year! Coming to the bonfire?")
        case .halloween: return theme == .haunted ? tr("Boo! Happy Halloween! Best night of the year here.") : tr("Happy Halloween! Guess what my costume is. No, really, guess.")
        case .harvestFeast: return tr("I'm so thankful for \(townName). And for you, mayor.")
        case .winterHolidays: return [tr("Happy holidays! Have you seen the lights?"), tr("Merry Christmas and happy holidays, mayor!"), tr("I love this time of year. Everyone's so kind.")][(day + c.id) % 3]
        }
    }

    mutating func holidayDay(into report: inout DayReport) {
        let tomorrow = day + 1
        guard let h = holiday(onDay: tomorrow) else { return }
        let key = tr("seen-\(h.rawValue)-\(realYear ?? ((tomorrow - 1) / 60 + 1))")
        guard !(holidaysDone ?? []).contains(key) else { return }
        holidaysDone = (holidaysDone ?? []) + [key]
        report.lines.append(tr("It's \(h.name)! Celebrate on the Town tab."))
        report.goodNews = true
    }
}
