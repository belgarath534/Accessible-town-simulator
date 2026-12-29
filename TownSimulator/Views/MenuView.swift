import SwiftUI

/// The first screen: your saved towns, and new towns in any world.
struct MenuView: View {
    @EnvironmentObject var store: GameStore
    @State private var newWorld: ThemeID?
    @State private var confirmDelete: GameStore.SaveSummary?
    @State private var showHelp = false
    @State private var makeOwn = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(tr("Build a town your way. Pick a world, and each one has its own music, buildings and vehicles. You can have as many towns as you like."))
                }
                if !store.saves.isEmpty {
                    Section {
                        ForEach(store.saves) { save in
                            townButton(save)
                        }
                    } header: {
                        Text(tr("Your towns")).accessibilityAddTraits(.isHeader)
                    }
                }
                Section {
                    ForEach(ThemeID.allCases) { theme in
                        worldButton(theme)
                    }
                    Button {
                        makeOwn = true
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tr("Make your own world")).font(.headline)
                            Text(tr("Start from any world, then name everything yourself: your people, money, food, buildings and more.")).font(.subheadline).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityHint(tr("Opens the world maker."))
                } header: {
                    Text(tr("Start a new town")).accessibilityAddTraits(.isHeader)
                }
                Section {
                    Button(tr("How to play")) { showHelp = true }
                    NavigationLink(tr("Credits")) { CreditsView() }
                }
            }
            .navigationTitle(tr("Accessible Town Simulator"))
            .sheet(item: $newWorld) { theme in
                NewTownView(theme: theme)
            }
            .sheet(isPresented: $makeOwn) {
                CustomWorldView()
            }
            .sheet(isPresented: $showHelp) {
                NavigationStack { HelpView() }
            }
            .confirmationDialog(tr("Delete \(confirmDelete?.townName ?? tr("this town"))?"), isPresented: Binding(get: { confirmDelete != nil }, set: { if !$0 { confirmDelete = nil } }), titleVisibility: .visible) {
                Button(tr("Delete it for good"), role: .destructive) {
                    if let s = confirmDelete { store.deleteSave(s.id) }
                }
                Button(tr("Keep it"), role: .cancel) {}
            } message: {
                Text(tr("This town will be gone for good. Your other towns stay."))
            }
        }
    }

    private func townButton(_ save: GameStore.SaveSummary) -> some View {
        Button {
            store.resume(save.id)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(save.townName).font(.headline)
                Text(tr("\(save.worldName). Day \(save.day), \(save.population) \(save.people)\(save.won ? tr(", won") : "")."))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint(tr("Continues this town."))
        .accessibilityActions {
            Button(tr("Delete this town")) { confirmDelete = save }
        }
        .contextMenu {
            Button(tr("Delete this town"), role: .destructive) { confirmDelete = save }
        }
    }

    private func worldButton(_ theme: ThemeID) -> some View {
        let info = Themes.info(theme)
        return Button {
            newWorld = theme
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(info.name).font(.headline)
                Text(info.tagline).font(.subheadline).foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint(tr("Starts a new town in this world."))
    }
}

struct NewTownView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss
    let theme: ThemeID
    @State private var name = ""

    var body: some View {
        let info = Themes.info(theme)
        NavigationStack {
            Form {
                Section {
                    Text(info.intro)
                }
                Section {
                    TextField(info.defaultTownName, text: $name)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.go)
                        .onSubmit(start)
                        .accessibilityLabel(tr("Town name"))
                        .accessibilityHint(tr("Leave it empty to use \(info.defaultTownName)."))
                } header: {
                    Text(tr("Name your town"))
                }
                Section {
                    Button(tr("Start building"), action: start)
                        .font(.headline)
                }
            }
            .navigationTitle(info.name)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(tr("Back")) { dismiss() }
                }
            }
        }
    }

    private func start() {
        dismiss()
        store.start(theme, townName: name)
    }
}
