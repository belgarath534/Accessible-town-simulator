import SwiftUI

/// The first screen: pick a world. Each world keeps its own saved town.
struct MenuView: View {
    @EnvironmentObject var store: GameStore
    @State private var newWorld: ThemeID?
    @State private var confirmRestart: ThemeID?
    @State private var showHelp = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Build a town your way. Pick a world, and each one has its own music, buildings and vehicles.")
                }
                Section {
                    ForEach(ThemeID.allCases) { theme in
                        worldButton(theme)
                    }
                } header: {
                    Text("Choose a world").accessibilityAddTraits(.isHeader)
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
            .sheet(isPresented: $showHelp) {
                NavigationStack { HelpView() }
            }
            .confirmationDialog("Start over?", isPresented: Binding(get: { confirmRestart != nil }, set: { if !$0 { confirmRestart = nil } }), titleVisibility: .visible) {
                Button("Delete my town and start over", role: .destructive) {
                    if let t = confirmRestart {
                        store.deleteSave(t)
                        newWorld = t
                    }
                }
                Button("Keep my town", role: .cancel) {}
            } message: {
                Text("Your saved town in this world will be gone for good.")
            }
        }
    }

    @ViewBuilder
    private func worldButton(_ theme: ThemeID) -> some View {
        let info = Themes.info(theme)
        let save = store.saves[theme]
        Button {
            if save != nil { store.resume(theme) } else { newWorld = theme }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(info.name).font(.headline)
                Text(info.tagline).font(.subheadline).foregroundStyle(.secondary)
                if let s = save {
                    Text("Continue \(s.townName), day \(s.day), \(s.population) \(s.people)\(s.won ? ", won" : "")")
                        .font(.subheadline)
                } else {
                    Text("New town").font(.subheadline)
                }
            }
            .padding(.vertical, 4)
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint(save != nil ? "Continues your town." : "Starts a new town.")
        .accessibilityActions {
            if save != nil {
                Button("Start over") { confirmRestart = theme }
            }
        }
        .contextMenu {
            if save != nil {
                Button("Start over", role: .destructive) { confirmRestart = theme }
            }
        }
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
