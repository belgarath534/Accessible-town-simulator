import Foundation

/// Big deliveries from countries around the world, ordered at a shop or the airport.
struct Country {
    var name: String
    var goods: String
    var gives: Resources
    var cost: Int
    var days: Int
    var happiness = 0
}

struct Delivery: Codable, Equatable {
    var country: String
    var goods: String
    var gives: Resources
    var happiness: Int
    var arrivesDay: Int
}

enum Deliveries {
    static let countries: [Country] = [
        Country(name: tr("Brazil"), goods: tr("coffee and tropical fruit"), gives: Resources(food: 80), cost: 140, days: 3),
        Country(name: tr("Japan"), goods: tr("electronics and strong steel"), gives: Resources(materials: 70), cost: 200, days: 4),
        Country(name: tr("Italy"), goods: tr("pasta and olive oil"), gives: Resources(food: 70), cost: 150, days: 3, happiness: 3),
        Country(name: tr("Canada"), goods: tr("lumber and maple syrup"), gives: Resources(food: 20, materials: 80), cost: 210, days: 4),
        Country(name: tr("India"), goods: tr("rice and spices"), gives: Resources(food: 100), cost: 160, days: 4),
        Country(name: tr("Germany"), goods: tr("machine parts"), gives: Resources(materials: 85), cost: 220, days: 3),
        Country(name: tr("Mexico"), goods: tr("corn and avocados"), gives: Resources(food: 75), cost: 130, days: 3),
        Country(name: tr("Australia"), goods: tr("iron and minerals"), gives: Resources(materials: 100), cost: 240, days: 5),
        Country(name: tr("France"), goods: tr("cheese and fresh bread"), gives: Resources(food: 60), cost: 150, days: 3, happiness: 4),
        Country(name: tr("Kenya"), goods: tr("tea and flowers"), gives: Resources(food: 50), cost: 120, days: 4, happiness: 5),
        Country(name: tr("Norway"), goods: tr("fresh fish"), gives: Resources(food: 90), cost: 170, days: 4),
        Country(name: tr("Egypt"), goods: tr("cotton and dates"), gives: Resources(food: 45, materials: 35), cost: 160, days: 4),
        Country(name: tr("South Korea"), goods: tr("solar panels and gadgets"), gives: Resources(materials: 75), cost: 210, days: 4, happiness: 2),
        Country(name: tr("Argentina"), goods: tr("beef and wheat"), gives: Resources(food: 95), cost: 165, days: 5),
    ]

    static func carrier(_ theme: ThemeID) -> String {
        switch theme {
        case .farm: return tr("freight train")
        case .space: return tr("cargo rocket from Earth")
        case .city: return tr("cargo plane")
        case .ocean: return tr("giant cargo ship")
        case .haunted: return tr("ghost ship")
        }
    }
}

extension GameState {
    var deliveriesOnTheWay: [Delivery] { deliveries ?? [] }

    var deliverySlots: Int { finishedCount(.airport) > 0 ? 2 : 1 }

    var canOrderDeliveries: Bool { finishedCount(.market) > 0 || finishedCount(.airport) > 0 }

    /// Bigger towns order bigger loads.
    var deliveryScale: Double { 1 + 0.25 * Double(townLevel) }

    /// Four countries are selling today; it changes every day.
    func countriesToday() -> [Int] {
        let n = Deliveries.countries.count
        var picks: [Int] = []
        var k = (day &* 7) % n
        while picks.count < 4 {
            if !picks.contains(k) { picks.append(k) }
            k = (k + 3 + day % 4) % n
        }
        return picks
    }

    func offer(_ index: Int) -> (gives: Resources, cost: Int, days: Int) {
        let c = Deliveries.countries[index]
        let fast = finishedCount(.airport) > 0 ? 1 : 0
        return (c.gives.scaled(deliveryScale), Int((Double(c.cost) * deliveryScale).rounded()), max(1, c.days - fast))
    }

    func orderCheck(_ index: Int) -> String? {
        if !canOrderDeliveries { return tr("Needs a \(info.building(.market).name) or a \(info.building(.airport).name).") }
        if deliveriesOnTheWay.count >= deliverySlots {
            return deliverySlots == 1 ? tr("A delivery is already on the way. An \(info.building(.airport).name) lets you have two at once.") : tr("Two deliveries are already on the way.")
        }
        let cost = offer(index).cost
        if stock.coins < cost { return tr("Need \(cost - stock.coins) more \(info.coins).") }
        return nil
    }

    mutating func order(_ index: Int) -> ActionResult {
        if let problem = orderCheck(index) { return ActionResult(ok: false, message: problem) }
        let c = Deliveries.countries[index]
        let o = offer(index)
        stock.coins -= o.cost
        deliveries = deliveriesOnTheWay + [Delivery(country: c.name, goods: c.goods, gives: o.gives, happiness: c.happiness, arrivesDay: day + o.days)]
        return ActionResult(ok: true, message: tr("Ordered \(c.goods) from \(c.name). It's coming by \(Deliveries.carrier(theme)) and arrives in \(days(o.days))."))
    }

    mutating func deliveryDay(into report: inout DayReport) {
        let tomorrow = day + 1
        var waiting: [Delivery] = []
        for d in deliveriesOnTheWay {
            if d.arrivesDay <= tomorrow {
                stock = stock + d.gives
                var line = tr("A big delivery from \(d.country) arrived by \(Deliveries.carrier(theme))! \(d.goods.prefix(1).uppercased() + d.goods.dropFirst()): \(info.describe(d.gives)).")
                if d.happiness > 0 {
                    modifiers.append(Modifier(text: tr("Treats from \(d.country)"), happiness: d.happiness, daysLeft: 3))
                    line += tr(" People love it.")
                }
                report.lines.append(line)
                report.goodNews = true
                countriesTraded = Array(Set((countriesTraded ?? []) + [d.country])).sorted()
            } else {
                waiting.append(d)
            }
        }
        deliveries = waiting
        // Now and then a country sends a gift on its own.
        if canOrderDeliveries && day >= 8 && roll() < 0.03 {
            let c = Deliveries.countries[Int(roll() * Double(Deliveries.countries.count)) % Deliveries.countries.count]
            let gift = c.gives.scaled(0.4 * deliveryScale)
            stock = stock + gift
            report.lines.append(tr("\(c.name) heard about \(townName) and sent a friendly gift of \(c.goods): \(info.describe(gift))."))
            report.goodNews = true
        }
    }
}
