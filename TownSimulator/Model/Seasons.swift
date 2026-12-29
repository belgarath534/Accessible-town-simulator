import Foundation

enum Season: String, Codable, CaseIterable {
    case spring, summer, fall, winter

    var name: String { Loc.word(rawValue.prefix(1).uppercased() + rawValue.dropFirst()) }

    /// Northern-hemisphere months: March to May is spring, and so on.
    static func from(month: Int) -> Season {
        switch month {
        case 3...5: return .spring
        case 6...8: return .summer
        case 9...11: return .fall
        default: return .winter
        }
    }
}

enum Seasons {
    /// Days per season when seasons pass in the game instead of following the calendar.
    static let length = 15

    static func foodFactor(_ s: Season) -> Double {
        switch s { case .spring: return 1.1; case .summer: return 1.2; case .fall: return 1.0; case .winter: return 0.85 }
    }
    static func materialsFactor(_ s: Season) -> Double { s == .fall ? 1.1 : 1 }
    static func energyFactor(_ s: Season) -> Double {
        switch s { case .summer: return 1.05; case .winter: return 1.15; default: return 1 }
    }
    static func mood(_ s: Season) -> (String, Int) {
        switch s {
        case .spring: return (tr("Spring is in the air"), 3)
        case .summer: return (tr("Summer sun"), 4)
        case .fall: return (tr("Cozy fall days"), 1)
        case .winter: return (tr("Cold winter"), -2)
        }
    }

    static func arrival(_ s: Season, _ info: ThemeInfo) -> String {
        switch s {
        case .spring: return tr("Spring has arrived! Flowers are blooming and \(info.food) grows faster.")
        case .summer: return tr("Summer is here! Long sunny days, the best for growing \(info.food), but cooling uses more \(info.energy).")
        case .fall: return tr("Fall is here. Leaves are turning, and it's harvest time. Workshops make more \(info.materials).")
        case .winter: return tr("Winter has come. It's cold, \(info.food) grows slowly, and heating uses more \(info.energy). Stock up!")
        }
    }

    /// Little things that happen during a season.
    static func events(_ s: Season, _ g: GameState) -> [EventTemplate] {
        let info = g.info
        let lvl = g.townLevel
        switch s {
        case .spring: return [
            EventTemplate(text: tr("The flower festival filled the streets with color."), effect: .happiness(8, days: 3)),
            EventTemplate(text: tr("Spring rain gave the crops a boost."), effect: .resources(Resources(food: 25 + 10 * lvl))),
            EventTemplate(text: tr("Spring cleaning day! People found old \(info.materials) to reuse."), effect: .resources(Resources(materials: 20 + 8 * lvl))),
        ]
        case .summer: return [
            EventTemplate(text: tr("A beach day! Everyone took the afternoon off to have fun."), effect: .happiness(8, days: 2)),
            EventTemplate(text: tr("A heat wave hit. Everyone is sweaty and cranky."), effect: .happiness(-6, days: 2)),
            EventTemplate(text: tr("Summer tourists came through and spent lots of \(info.coins)."), effect: .resources(Resources(coins: 50 + 25 * lvl))),
        ]
        case .fall: return [
            EventTemplate(text: tr("The harvest festival! Pumpkins, pies and music everywhere."), effect: .happiness(8, days: 3)),
            EventTemplate(text: tr("A great harvest filled the storehouses."), effect: .resources(Resources(food: 40 + 15 * lvl))),
            EventTemplate(text: tr("A big fall storm knocked things over. Repairs cost \(info.materials)."), effect: .resources(Resources(materials: -(15 + 5 * lvl)))),
        ]
        case .winter: return [
            EventTemplate(text: tr("Snow day! Kids built snowmen and everyone had hot cocoa."), effect: .happiness(7, days: 2)),
            EventTemplate(text: tr("The winter holidays! Lights, gifts and family dinners."), effect: .happiness(10, days: 3)),
            EventTemplate(text: tr("A freezing night burst some pipes. Repairs cost \(info.materials)."), effect: .resources(Resources(materials: -(15 + 5 * lvl)))),
        ]
        }
    }

    static func smallTalk(_ s: Season, _ g: GameState) -> String {
        switch s {
        case .spring: return tr("Can you smell the flowers? I love spring in \(g.townName).")
        case .summer: return tr("It's so hot today! I could use a cold drink.")
        case .fall: return tr("I love fall. Cozy sweaters and warm \(g.info.food).")
        case .winter: return tr("Brr! Stay warm out there, mayor.")
        }
    }
}

extension GameState {
    var season: Season {
        if let m = realMonth { return Season.from(month: m) }
        return Season.allCases[((day - 1) / Seasons.length) % 4]
    }

    /// The season that comes with the next day, used when the day ends.
    func season(onDay d: Int) -> Season {
        if let m = realMonth { return Season.from(month: m) }
        return Season.allCases[((d - 1) / Seasons.length) % 4]
    }

    mutating func seasonDay(into report: inout DayReport) {
        let next = season(onDay: day + 1)
        if lastSeason != next {
            if lastSeason != nil { report.lines.append(Seasons.arrival(next, info)) }
            lastSeason = next
            seasonsSeen = Array(Set((seasonsSeen ?? []) + [next])).sorted { $0.rawValue < $1.rawValue }
        }
        guard day >= 3, roll() < 0.08 else { return }
        let pool = Seasons.events(next, self)
        let event = pool[Int(roll() * Double(pool.count)) % pool.count]
        switch event.effect {
        case .resources(let r):
            stock = stock + r
            stock = Resources(coins: max(0, stock.coins), food: max(0, stock.food), materials: max(0, stock.materials))
            report.lines.append("\(event.text) \(info.describe(r, signed: true)).")
        case .happiness(let h, let d):
            modifiers.append(Modifier(text: event.text, happiness: h, daysLeft: d))
            report.lines.append(event.text)
        case .newcomers:
            break
        }
    }
}
