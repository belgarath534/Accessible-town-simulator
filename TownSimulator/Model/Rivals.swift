import Foundation

// MARK: - A rival in town

enum Rivals {
    static let startDay = 12
    static let strength = 3
    static let saleCost = 40
    static let saleCooldown = 4
    static let marketCut = 0.85
    static func buyOutCost(_ level: Int) -> Int { 150 + 50 * level }
}

extension GameState {
    var rivalCitizen: Citizen? { rivalID.flatMap { citizen($0) } }

    /// The rival's shop takes customers from yours.
    func rivalFactor(_ kind: BuildingKind) -> Double {
        kind == .market && rivalCitizen != nil ? Rivals.marketCut : 1
    }

    var rivalAbout: String? {
        guard let r = rivalCitizen else { return nil }
        let left = rivalStrength ?? Rivals.strength
        return tr("\(r.name) the \(r.role) runs a rival shop and keeps talking about you behind your back. Your \(info.building(.market).name) earns 15 percent less. Their shop has \(left) of \(Rivals.strength) strength left.")
    }

    func saleCheck() -> String? {
        if rivalCitizen == nil { return tr("No rival right now.") }
        if finishedCount(.market) == 0 { return tr("You need a \(info.building(.market).name) to hold a sale.") }
        if let last = lastSale, day - last < Rivals.saleCooldown { return tr("Your shops need a break. Next sale in \(days(Rivals.saleCooldown - (day - last))).") }
        if stock.coins < Rivals.saleCost { return tr("A sale costs \(Rivals.saleCost) \(info.coins).") }
        return nil
    }

    mutating func holdSale() -> ActionResult {
        if let problem = saleCheck() { return ActionResult(ok: false, message: problem) }
        guard let r = rivalCitizen else { return ActionResult(ok: false, message: tr("No rival right now.")) }
        stock.coins -= Rivals.saleCost
        lastSale = day
        let left = max(0, (rivalStrength ?? Rivals.strength) - 1)
        rivalStrength = left
        if left == 0 {
            return endRivalry(r, tr("Your big sale empties \(r.name)'s shop. They close it for good. \(r.name): \"Fine. You win. ...Nice sale, by the way.\""), friendship: 5)
        }
        return ActionResult(ok: true, message: tr("Huge sale at your \(info.building(.market).name)! Lines out the door. \(r.name)'s shop is nearly empty. \(left) more and they'll give up."))
    }

    func buyOutCheck() -> String? {
        if rivalCitizen == nil { return tr("No rival right now.") }
        let cost = Rivals.buyOutCost(townLevel)
        return stock.coins >= cost ? nil : tr("Buying them out costs \(cost) \(info.coins).")
    }

    mutating func buyOutRival() -> ActionResult {
        if let problem = buyOutCheck() { return ActionResult(ok: false, message: problem) }
        guard let r = rivalCitizen else { return ActionResult(ok: false, message: tr("No rival right now.")) }
        stock.coins -= Rivals.buyOutCost(townLevel)
        return endRivalry(r, tr("You buy \(r.name)'s shop. They take the money, but they're not happy about it."), friendship: -10)
    }

    func peaceCheck() -> String? {
        guard let r = rivalCitizen else { return tr("No rival right now.") }
        return r.friendship >= 60 ? nil : tr("\(r.name) doesn't trust you yet. Become friends first, \(r.friendship) of 60.")
    }

    mutating func makePeace() -> ActionResult {
        if let problem = peaceCheck() { return ActionResult(ok: false, message: problem) }
        guard let r = rivalCitizen else { return ActionResult(ok: false, message: tr("No rival right now.")) }
        let shop = buildings.first { $0.kind == .market && $0.isWorking }
        var line = tr("\(r.name): \"You know what? You're alright, mayor. I'm closing my shop.\"")
        if let shop, staffNamed(shop).count < jobs(for: shop) {
            change(r.id) { $0.workplace = shop.id }
            line += tr(" They join your \(name(of: shop)) instead, and bring all their customers.")
        }
        return endRivalry(r, line, friendship: 10)
    }

    private mutating func endRivalry(_ r: Citizen, _ line: String, friendship: Int) -> ActionResult {
        change(r.id) { $0.friendship += friendship }
        rivalID = nil
        rivalStrength = nil
        if challengerID == r.id { challengerID = nil }
        grant(.rivalBeaten)
        return ActionResult(ok: true, message: line)
    }

    mutating func rivalDay(into report: inout DayReport) {
        if let r = rivalCitizen {
            guard roll() < 0.25 else { return }
            switch Int(roll() * 3) {
            case 0:
                modifiers.append(Modifier(text: tr("\(r.name)'s posters"), happiness: -3, daysLeft: 2))
                report.lines.append(tr("\(r.name) put up posters saying the mayor is lazy. Some people believe them."))
            case 1:
                let lost = min(stock.coins, 15 + 5 * townLevel)
                stock.coins -= lost
                report.lines.append(tr("\(r.name) undercut your prices and stole customers. You lost \(lost) \(info.coins)."))
            default:
                if let friend = people.filter({ $0.id != r.id && $0.friendship >= 30 }).randomElementSeeded(&self) {
                    change(friend.id) { $0.friendship -= 3 }
                    report.lines.append(tr("\(r.name) told \(friend.name) some gossip about you. \(friend.name) seems a little colder."))
                }
            }
            return
        }
        if rivalID != nil { rivalID = nil }
        guard day >= Rivals.startDay, finishedCount(.market) > 0, roll() < 0.05 else { return }
        let candidates = people.filter { ($0.personality == .ambitious || $0.personality == .grumpy) && $0.friendship < 35
            && $0.romance == .none && $0.yourKid != true }
        guard let r = candidates.randomElementSeeded(&self) else { return }
        rivalID = r.id
        rivalStrength = Rivals.strength
        report.lines.append(tr("\(r.name) the \(r.role) opened a rival shop across the street, and says they could run this town better than you. Deal with them on the Town tab."))
        report.badNews = true
    }
}
