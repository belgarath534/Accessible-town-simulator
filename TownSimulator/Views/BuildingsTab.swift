import SwiftUI

/// The buildings you own. Open one to upgrade it, stop its construction, or tear it down.
/// VoiceOver users can also swipe up or down on a building for quick actions.
struct BuildingsTab: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        NavigationStack {
            if let g = store.game {
                let e = store.economy
                List {
                    Section {
                        Text("\(g.buildings.count) buildings, \(g.buildings.filter { $0.isBusy }.count) being worked on. Land: \(g.buildings.count) of \(g.landLimit).")
                    }
                    // Only the groups you have buildings in, worked out first so the list never
                    // loses a group that appears later (a first Special building, say).
                    ForEach(groups(g), id: \.category) { group in
                        let list = group.buildings
                            Section {
                                ForEach(list) { b in
                                    NavigationLink {
                                        BuildingDetailView(id: b.id)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(g.name(of: b)).font(.headline)
                                            Text(g.status(of: b, e)).font(.subheadline).foregroundStyle(.secondary)
                                        }
                                        .accessibilityElement(children: .combine)
                                    }
                                    .accessibilityActions {
                                        if g.upgradeCheck(b) == .ok {
                                            Button("Upgrade") { store.upgrade(b.id) }
                                        }
                                        if b.isBusy {
                                            Button(b.upgrading ? "Stop upgrade" : "Cancel construction") { store.cancel(b.id) }
                                        }
                                    }
                                }
                            } header: {
                                Text(categoryTitle(group.category)).accessibilityAddTraits(.isHeader)
                            }
                    }
                }
                .textCase(nil)
                .navigationTitle("Buildings")
                .endDayToolbar()
            }
        }
    }

    private struct Group { var category: BuildingCategory; var buildings: [Building] }

    private func groups(_ g: GameState) -> [Group] {
        BuildingCategory.allCases.compactMap { category in
            let list = g.buildings.filter { Catalog.stats($0.kind).category == category }
                .sorted { (g.info.building($0.kind).name, $0.number) < (g.info.building($1.kind).name, $1.number) }
            return list.isEmpty ? nil : Group(category: category, buildings: list)
        }
    }

    private func categoryTitle(_ c: BuildingCategory) -> String {
        switch c {
        case .homes: return "Homes"
        case .work: return "Work"
        case .services: return "Services"
        case .special: return "Special"
        }
    }
}

struct BuildingDetailView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss
    let id: Int
    @State private var confirmDemolish = false

    var body: some View {
        if let g = store.game, let b = g.buildings.first(where: { $0.id == id }) {
            let info = g.info
            let s = Catalog.stats(b.kind)
            List {
                Section {
                    Text(g.status(of: b, store.economy))
                    Text(info.building(b.kind).about).foregroundStyle(.secondary)
                }
                if b.isWorking {
                    SpecialActions(kind: b.kind)
                }
                Section {
                    if let check = g.upgradeCheck(b) {
                        let cost = Catalog.upgradeCost(b.kind, toLevel: b.level + 1)
                        Button {
                            store.upgrade(b.id)
                        } label: {
                            VStack(alignment: .leading) {
                                Text("Upgrade to level \(b.level + 1)").font(.headline)
                                Text("Costs \(info.describe(cost)). Takes \(g.days(s.days)). \(check == .ok ? "Can afford." : g.explain(check))")
                                    .font(.subheadline)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    } else if !b.isBusy && b.level >= s.maxLevel {
                        Text("This is the top level.")
                    }
                    if b.isBusy {
                        Button(b.upgrading ? "Stop upgrade and get everything back" : "Cancel construction and get everything back") {
                            store.cancel(b.id)
                            if !b.upgrading { dismiss() }
                        }
                    } else {
                        Button("Tear down", role: .destructive) { confirmDemolish = true }
                    }
                }
            }
            .navigationTitle(g.name(of: b))
            .confirmationDialog("Tear down \(g.name(of: b))?", isPresented: $confirmDemolish, titleVisibility: .visible) {
                Button("Tear it down", role: .destructive) {
                    store.demolish(b.id)
                    if store.game?.buildings.contains(where: { $0.id == id }) == false { dismiss() }
                }
                Button("Keep it", role: .cancel) {}
            } message: {
                Text("You get back half the \(info.materials) it cost.")
            }
        } else {
            Text("This building is gone.")
        }
    }
}
