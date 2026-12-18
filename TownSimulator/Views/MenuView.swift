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
                    Text("Build a town your way. Pick a world, and each one has its own music, buildings and vehicles. You can have as many towns as you like.")
                }
                if !store.saves.isEmpty {
                    Section {
                        ForEach(store.saves) { save in
                            townButton(save)
                        }
                    } header: {
                        Text("Your towns").accessibilityAddTraits(.isHeader)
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
                            Text("Make your own world").font(.headline)
                            Text("Start from any world, then name everything yourself: your people, money, food, buildings and more.").font(.subheadline).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityHint("Opens the world maker.")
                } header: {
                    Text("Start a new town").accessibilityAddTraits(.isHeader)
                }
                Section {
                    Button("How to play") { showHelp = true }
                    NavigationLink("Credits") { CreditsView() }
                }
            }
            .navigationTitle("Accessible Town Simulator")
            .sheet(item: $newWorld) { theme in
                NewTownView(theme: theme)
            }
            .sheet(isPresented: $makeOwn) {
                CustomWorldView()
            }
            .sheet(isPresented: $showHelp) {
                NavigationStack { HelpView() }
            }
            .confirmationDialog("Delete \(confirmDelete?.townName ?? "this town")?", isPresented: Binding(get: { confirmDelete != nil }, set: { if !$0 { confirmDelete = nil } }), titleVisibility: .visible) {
                Button("Delete it for good", role: .destructive) {
                    if let s = confirmDelete { store.deleteSave(s.id) }
                }
                Button("Keep it", role: .cancel) {}
            } message: {
                Text("This town will be gone for good. Your other towns stay.")
            }
        }
    }

    private func townButton(_ save: GameStore.SaveSummary) -> some View {
        Button {
            store.resume(save.id)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(save.townName).font(.headline)
                Text("\(save.worldName). Day \(save.day), \(save.population) \(save.people)\(save.won ? ", won" : "").")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint("Continues this town.")
        .accessibilityActions {
            Button("Delete this town") { confirmDelete = save }
        }
        .contextMenu {
            Button("Delete this town", role: .destructive) { confirmDelete = save }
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
        .accessibilityHint("Starts a new town in this world.")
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
                        .accessibilityLabel("Town name")
                        .accessibilityHint("Leave it empty to use \(info.defaultTownName).")
                } header: {
                    Text("Name your town")
                }
                Section {
                    Button("Start building", action: start)
                        .font(.headline)
                }
            }
            .navigationTitle(info.name)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Back") { dismiss() }
                }
            }
        }
    }

    private func start() {
        dismiss()
        store.start(theme, townName: name)
    }
}
