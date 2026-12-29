import SwiftUI

/// Everything you can build, sorted into homes, work, services and special.
struct BuildScreen: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        SwiftUI.Group {
            if let g = store.game {
                List {
                    Section {
                        Text(tr("You have \(g.info.describe(g.stock)). Land: \(g.buildings.count) of \(g.landLimit) used."))
                        let cost = g.nextLandCost
                        let canAfford = g.stock.covers(cost)
                        Button {
                            store.buyLand()
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(tr("Buy more land")).font(.headline)
                                Text(tr("Room for \(Catalog.plotsPerPurchase) more buildings. Costs \(g.info.describe(cost)).")).font(.subheadline)
                                Text(canAfford ? tr("Can buy.") : tr("Need \(g.info.describe(g.stock.shortfall(for: cost))) more."))
                                    .font(.subheadline)
                                    .foregroundStyle(canAfford ? Color.green : Color.orange)
                            }
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityHint(tr("Each time you buy land, the next piece costs a bit more."))
                    }
                    ForEach(BuildingCategory.allCases, id: \.self) { category in
                        Section {
                            ForEach(BuildingKind.allCases.filter { Catalog.stats($0).category == category }, id: \.self) { kind in
                                BuildRow(kind: kind)
                            }
                        } header: {
                            Text(title(category)).accessibilityAddTraits(.isHeader)
                        }
                    }
                }
                .textCase(nil)
                .navigationTitle(tr("Build"))
                .endDayToolbar()
            }
        }
    }

    private func title(_ c: BuildingCategory) -> String {
        switch c {
        case .homes: return tr("Homes")
        case .work: return tr("Work")
        case .services: return tr("Services")
        case .special: return tr("Special")
        }
    }
}

struct BuildRow: View {
    @EnvironmentObject var store: GameStore
    let kind: BuildingKind

    var body: some View {
        if let g = store.game {
            let info = g.info
            let s = Catalog.stats(kind)
            let check = g.check(kind)
            let thing = info.building(kind)
            let owned = g.buildings.filter { $0.kind == kind }.count
            Button {
                store.build(kind)
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(thing.name).font(.headline)
                        Spacer()
                        if owned > 0 { Text(tr("You have \(owned)")).font(.caption).foregroundStyle(.secondary) }
                    }
                    Text(availability(check, g)).font(.subheadline)
                        .foregroundStyle(check == .ok ? Color.green : Color.orange)
                    Text(tr("Costs \(info.describe(s.cost)). Takes \(g.days(s.days)).")).font(.subheadline)
                    Text(effects(s, info)).font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(.vertical, 3)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(tr("\(thing.name). \(availability(check, g)) Costs \(info.describe(s.cost)). Takes \(g.days(s.days)). \(effects(s, info))\(owned > 0 ? tr(" You have \(owned).") : "")"))
            .accessibilityHint(thing.about)
            .accessibilityAddTraits(.isButton)
        }
    }

    private func availability(_ c: BuildCheck, _ g: GameState) -> String {
        c == .ok ? tr("Can build.") : g.explain(c)
    }

    private func effects(_ s: BuildingStats, _ info: ThemeInfo) -> String {
        var parts: [String] = []
        if s.housing > 0 { parts.append(tr("Homes for \(s.housing)")) }
        if s.jobs > 0 { parts.append(tr("\(s.jobs) jobs")) }
        if !s.makes.isZero { parts.append(tr("makes up to \(info.describe(s.makes)) a day")) }
        if s.energyMade > 0 { parts.append(tr("makes \(s.energyMade) \(info.energy)")) }
        if s.happiness > 0 { parts.append(tr("raises happiness")) }
        if s.productionBonus > 0 { parts.append(tr("all workplaces make \(s.productionBonus) percent more")) }
        if s.garageSlots > 0 { parts.append(tr("room for \(s.garageSlots) vehicles")) }
        if s.energyUse > 0 { parts.append(tr("uses \(s.energyUse) \(info.energy)")) }
        if s.upkeep > 0 { parts.append(tr("upkeep \(s.upkeep) \(info.coins) a day")) }
        guard !parts.isEmpty else { return "" }
        return parts.joined(separator: ", ").prefix(1).uppercased() + parts.joined(separator: ", ").dropFirst() + "."
    }
}
