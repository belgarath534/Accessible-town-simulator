import SwiftUI

/// The buildings you own. Enter one to see who's inside, hire people, upgrade it, stop its construction, or tear it down.
/// VoiceOver users can also swipe up or down on a building for quick actions.
struct BuildingsScreen: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        SwiftUI.Group {
            if let g = store.game {
                let e = store.economy
                List {
                    Section {
                        Text(tr("\(g.buildings.count) buildings, \(g.buildings.filter { $0.isBusy }.count) being worked on. Land: \(g.buildings.count) of \(g.landLimit)."))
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
                                    .accessibilityHint(tr("Go inside."))
                                    .accessibilityActions {
                                        if g.upgradeCheck(b) == .ok {
                                            Button(tr("Upgrade")) { store.upgrade(b.id) }
                                        }
                                        if b.isBusy {
                                            Button(b.upgrading ? tr("Stop upgrade") : tr("Cancel construction")) { store.cancel(b.id) }
                                        }
                                    }
                                }
                            } header: {
                                Text(categoryTitle(group.category)).accessibilityAddTraits(.isHeader)
                            }
                    }
                }
                .textCase(nil)
                .navigationTitle(tr("Buildings"))
                .navigationDestination(isPresented: Binding(get: { store.demoBuildingID != nil },
                                                             set: { if !$0 { store.demoOpen = nil } })) {
                    if let id = store.demoBuildingID { BuildingDetailView(id: id) }
                }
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
        case .homes: return tr("Homes")
        case .work: return tr("Work")
        case .services: return tr("Services")
        case .special: return tr("Special")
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
                    Text(g.scene(b, store.economy))
                    if let petLine = g.petInside(b) { Text(petLine) }
                    Text(g.status(of: b, store.economy))
                    Text(info.building(b.kind).about).foregroundStyle(.secondary)
                } header: {
                    Text(tr("Inside")).accessibilityAddTraits(.isHeader)
                }
                let here = g.peopleInside(b)
                Section {
                    if here.isEmpty {
                        Text(b.isWorking ? tr("Nobody you know is here right now.") : tr("Only builders are here for now."))
                    }
                    ForEach(here) { c in
                        NavigationLink {
                            CitizenView(id: c.id)
                        } label: {
                            Text(tr("\(c.name) the \(c.role), \(c.workplace == b.id ? tr("works here") : tr("visiting")). \(Social.friendshipWord(c))."))
                        }
                        .accessibilityActions {
                            Button(tr("Ask how they're doing")) { store.converse(c.id, .howAreYou) }
                        }
                    }
                } header: {
                    Text(tr("People here")).accessibilityAddTraits(.isHeader)
                }
                if b.isWorking {
                    SpecialActions(kind: b.kind)
                }
                if g.jobsPerShift(b) > 0 {
                    StaffSection(id: b.id)
                }
                Section {
                    if let check = g.upgradeCheck(b) {
                        let cost = Catalog.upgradeCost(b.kind, toLevel: b.level + 1)
                        Button {
                            store.upgrade(b.id)
                        } label: {
                            VStack(alignment: .leading) {
                                Text(tr("Upgrade to level \(b.level + 1)")).font(.headline)
                                Text(tr("Costs \(info.describe(cost)). Takes \(g.days(s.days)). \(check == .ok ? tr("Can afford.") : g.explain(check))"))
                                    .font(.subheadline)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    } else if !b.isBusy && b.level >= s.maxLevel {
                        Text(tr("This is the top level."))
                    }
                    if b.isBusy {
                        Button(b.upgrading ? tr("Stop upgrade and get everything back") : tr("Cancel construction and get everything back")) {
                            store.cancel(b.id)
                            if !b.upgrading { dismiss() }
                        }
                    } else {
                        Button(tr("Tear down"), role: .destructive) { confirmDemolish = true }
                    }
                }
            }
            .navigationTitle(g.name(of: b))
            .onAppear { store.enter(b) }
            .onDisappear { store.leaveBuilding() }
            .confirmationDialog(tr("Tear down \(g.name(of: b))?"), isPresented: $confirmDemolish, titleVisibility: .visible) {
                Button(tr("Tear it down"), role: .destructive) {
                    store.demolish(b.id)
                    if store.game?.buildings.contains(where: { $0.id == id }) == false { dismiss() }
                }
                Button(tr("Keep it"), role: .cancel) {}
            } message: {
                Text(tr("You get back half the \(info.materials) it cost."))
            }
        } else {
            Text(tr("This building is gone."))
        }
    }
}

/// Jobs inside a building: shifts, who gets workers first, and residents you hire.
struct StaffSection: View {
    @EnvironmentObject var store: GameStore
    let id: Int

    var body: some View {
        if let g = store.game, let b = g.buildings.first(where: { $0.id == id }) {
            let e = store.economy
            let info = g.info
            Section {
                Text(tr("\(e.workers[b.id] ?? 0) of \(g.jobs(for: b)) jobs filled. Runs \(Inside.shiftName(g.shifts(b))). \(e.unemployed) \(info.people) in town have no job."))
                if g.shifts(b) < Inside.maxShifts {
                    let cost = g.shiftCost(b)
                    let problem = g.shiftCheck(b)
                    Button {
                        store.addShift(b.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr("Add another shift")).font(.headline)
                            Text(tr("\(g.jobsPerShift(b)) more jobs. Costs \(info.describe(cost)), plus a little more upkeep and \(info.energy). \(problem ?? tr("Can afford."))")).font(.subheadline)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityHint(tr("More shifts put people without jobs to work here, so it makes more."))
                }
                if g.shifts(b) > 1 {
                    Button(tr("Remove a shift")) { store.removeShift(b.id) }
                }
                Toggle(tr("Hire here first"), isOn: Binding(get: { b.hireFirst ?? false }, set: { _ in store.toggleHireFirst(b.id) }))
                    .accessibilityHint(tr("Workers fill this building before any other."))
            } header: {
                Text(tr("Jobs and shifts")).accessibilityAddTraits(.isHeader)
            }
            Section {
                let staff = g.staffNamed(b)
                if staff.isEmpty {
                    Text(tr("No residents you know work here. Each one you hire adds 5 percent, up to 3 of them, or 15 percent if the job fits their skills."))
                }
                ForEach(staff) { c in
                    Text(tr("\(c.name) the \(c.role)\(g.fitsJob(c, b.kind) ? tr(", a perfect fit, adds 15 percent") : tr(", adds 5 percent"))"))
                    Button(tr("Let \(c.name) go")) { store.letGo(c.id) }
                }
                // Residents whose skills fit come first.
                let options = g.people.filter { g.canHire($0, at: b) == nil }.sorted { g.fitsJob($0, b.kind) && !g.fitsJob($1, b.kind) }
                if !options.isEmpty {
                    Menu {
                        ForEach(options) { c in
                            Button(tr("\(c.name) the \(c.role)\(g.fitsJob(c, b.kind) ? tr(", perfect fit") : "")\(g.workplace(c).map { tr(", now at \(g.name(of: $0))") } ?? tr(", no job picked"))")) {
                                store.hire(c.id, at: b.id)
                            }
                        }
                    } label: {
                        Text(tr("Give a resident a job here"))
                    }
                }
            } header: {
                Text(tr("Residents working here")).accessibilityAddTraits(.isHeader)
            }
        }
    }
}
