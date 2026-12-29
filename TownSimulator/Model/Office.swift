import Foundation

/// How much tax the town pays, set from the Town Hall.
enum TaxRate: String, Codable, CaseIterable {
    case low, normal, high

    var word: String { rawValue }
    var factor: Double {
        switch self { case .low: return 0.6; case .normal: return 1; case .high: return 1.5 }
    }
    var mood: Int {
        switch self { case .low: return 5; case .normal: return 0; case .high: return -8 }
    }
}

/// One line of the money report: what it is, and how much a day.
struct BudgetLine: Identifiable {
    var id: String { name }
    var name: String
    var amount: Int
}

extension GameState {
    var taxRate: TaxRate { taxes ?? .normal }

    mutating func setTaxes(_ rate: TaxRate) -> ActionResult {
        guard rate != taxRate else { return ActionResult(ok: false, message: tr("Taxes are already \(rate.word).")) }
        let before = taxRate
        taxes = rate == .normal ? nil : rate
        let line: String
        switch rate {
        case .low: line = tr("Taxes are now low. \(info.people.capitalized) cheer, but less money comes in.")
        case .normal: line = before == .low ? tr("Taxes are back to normal. A few grumbles, but people understand.") : tr("Taxes are back to normal. People breathe a sigh of relief.")
        case .high: line = tr("Taxes are now high. More money comes in, but \(info.people) aren't happy about it.")
        }
        return ActionResult(ok: true, message: line + tr(" Taxes bring in \(economy().taxes) \(info.coins) a day now."))
    }

    /// Where money comes from and goes, a day at a time, biggest first.
    func budget(_ e: Economy) -> (income: [BudgetLine], costs: [BudgetLine]) {
        var income: [String: Int] = [:], costs: [String: Int] = [:]
        for b in buildings where b.isWorking {
            let name = info.building(b.kind).name
            if let out = e.output[b.id], out.coins > 0 { income[name, default: 0] += out.coins }
            let s = Catalog.stats(b.kind)
            let extra = shifts(b) - 1
            let up = s.upkeep * b.level + max(1, s.upkeep) * b.level * extra
            if up > 0 { costs[name, default: 0] += up }
        }
        let vehicleIncome = vehicles.reduce(0) { $0 + Int((Double(Catalog.stats($1.kind).coinsPerDay) * (0.8 + happiness / 250.0)).rounded()) }
        if vehicleIncome > 0 { income[tr("Vehicles"), default: 0] += vehicleIncome }
        let vehicleCost = vehicles.reduce(0) { $0 + Catalog.stats($1.kind).upkeep }
        if vehicleCost > 0 { costs[tr("Vehicles"), default: 0] += vehicleCost }
        income[tr("Taxes (\(taxRate.word))")] = e.taxes
        if law(.freeHealth) { costs[tr("Law: \(Laws.name(.freeHealth))")] = population / 5 }
        if law(.petFriendly) { costs[tr("Law: \(Laws.name(.petFriendly))")] = 2 }
        func sorted(_ d: [String: Int]) -> [BudgetLine] {
            d.filter { $0.value > 0 }.map { BudgetLine(name: $0.key, amount: $0.value) }.sorted { $0.amount > $1.amount }
        }
        return (sorted(income), sorted(costs))
    }

    /// Buildings with the power they make or use, biggest first.
    func powerList(_ e: Economy) -> (makers: [(Building, Int)], users: [(Building, Int)]) {
        let makers = buildings.compactMap { b in e.outputEnergy[b.id].map { (b, $0) } }.filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }
        let users = buildings.compactMap { b in e.energyUseBy[b.id].map { (b, $0) } }.filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }
        return (makers, users)
    }

    /// Food makers with what they make today.
    func foodList(_ e: Economy) -> [(Building, Int)] {
        buildings.compactMap { b in e.output[b.id].map { (b, $0.food) } }.filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }
    }

    /// Days of food left at today's pace, or nil when food is growing.
    func foodDaysLeft(_ e: Economy) -> Int? {
        e.net.food < 0 ? stock.food / -e.net.food : nil
    }

    /// Working buildings that have fewer workers than jobs.
    func understaffed(_ e: Economy) -> [(Building, Int, Int)] {
        buildings.filter { $0.isWorking && jobs(for: $0) > 0 }
            .map { ($0, e.workers[$0.id] ?? 0, jobs(for: $0)) }
            .filter { $0.1 < $0.2 }
    }
}
