import SwiftUI

/// Buy and sell vehicles. They need space in a garage building.
struct VehiclesScreen: View {
    @EnvironmentObject var store: GameStore
    @State private var selling: Vehicle?

    var body: some View {
        SwiftUI.Group {
            if let g = store.game {
                let info = g.info
                List {
                    Section {
                        Text(tr("\(capitalized(info.garageWord)): \(g.vehicles.count) of \(g.garageSlots) used."))
                        if g.garageSlots == 0 {
                            Text(tr("Build a \(info.building(.garage).name) in the Town Hall, under Build to park vehicles."))
                        }
                    }
                    Section {
                        ForEach(VehicleKind.allCases, id: \.self) { kind in
                            buyButton(kind, g)
                        }
                    } header: {
                        Text(tr("Buy")).accessibilityAddTraits(.isHeader)
                    }
                    Section {
                        if g.vehicles.isEmpty {
                            Text(tr("No vehicles yet."))
                        }
                        ForEach(g.vehicles) { v in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(g.name(of: v)).font(.headline)
                                Text(info.vehicle(v.kind).about).font(.subheadline).foregroundStyle(.secondary)
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityActions {
                                Button(tr("Sell")) { selling = v }
                            }
                            .swipeActions {
                                Button(tr("Sell"), role: .destructive) { selling = v }
                            }
                        }
                    } header: {
                        Text(tr("Your vehicles")).accessibilityAddTraits(.isHeader)
                    }
                }
                .textCase(nil)
                .navigationTitle(tr("Vehicles"))
                .endDayToolbar()
                .confirmationDialog(sellTitle(g), isPresented: Binding(get: { selling != nil }, set: { if !$0 { selling = nil } }), titleVisibility: .visible) {
                    Button(tr("Sell it"), role: .destructive) {
                        if let v = selling { store.sell(v.id) }
                        selling = nil
                    }
                    Button(tr("Keep it"), role: .cancel) { selling = nil }
                } message: {
                    Text(tr("You get back half of what it cost."))
                }
            }
        }
    }

    private func buyButton(_ kind: VehicleKind, _ g: GameState) -> some View {
        let info = g.info
        let s = Catalog.stats(kind)
        let check = g.check(kind)
        var effect = ""
        if s.happiness > 0 { effect = tr("Raises happiness.") }
        if s.haulBonus > 0 { effect = tr("\(capitalized(info.food)) and \(info.materials) output up \(s.haulBonus) percent.") }
        if s.coinsPerDay > 0 { effect = tr("Earns about \(s.coinsPerDay) \(info.coins) a day.") + (s.happiness > 0 ? tr(" Raises happiness.") : "") }
        if s.protects { effect = tr("Fewer bad surprises.") }
        if s.buildsFaster { effect = tr("New buildings and upgrades take a day less.") }
        let status = check == .ok ? tr("Can buy.") : g.explain(check)
        let label = tr("\(info.vehicle(kind).name). \(status) Costs \(info.describe(s.cost)). \(effect) Upkeep \(s.upkeep) \(info.coins) a day.")
        return Button {
            store.buy(kind)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(info.vehicle(kind).name).font(.headline)
                Text(status).font(.subheadline).foregroundStyle(check == .ok ? Color.green : Color.orange)
                Text(tr("Costs \(info.describe(s.cost)). \(effect) Upkeep \(s.upkeep) \(info.coins) a day.")).font(.subheadline)
            }
            .padding(.vertical, 3)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityHint(info.vehicle(kind).about)
        .accessibilityAddTraits(.isButton)
    }

    private func sellTitle(_ g: GameState) -> String {
        guard let v = selling else { return tr("Sell?") }
        return tr("Sell \(g.name(of: v))?")
    }

    private func capitalized(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }
}
