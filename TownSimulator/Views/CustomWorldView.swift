import SwiftUI

/// The name fields for a world of your own, shared by the world maker and Settings.
struct WorldNameFields: View {
    @Binding var world: CustomWorld
    let base: ThemeID

    var body: some View {
        let info = Themes.info(base)
        Section {
            field(tr("World name"), tr("Your own world"), $world.name)
            field(tr("What your people are called"), info.people, $world.people)
            field(tr("Money"), info.coins, $world.coins)
            field(tr("Food"), info.food, $world.food)
            field(tr("Building materials"), info.materials, $world.materials)
            field(tr("Power"), info.energy, $world.energy)
        } header: {
            Text(tr("Name your world")).accessibilityAddTraits(.isHeader)
        } footer: {
            Text(tr("Leave any box empty to keep the \(info.name) name."))
        }
        Section {
            ForEach(BuildingKind.allCases, id: \.self) { kind in
                field(info.building(kind).name, info.building(kind).name, binding(\.buildings, kind.rawValue))
            }
        } header: {
            Text(tr("Rename buildings (optional)")).accessibilityAddTraits(.isHeader)
        }
        Section {
            ForEach(VehicleKind.allCases, id: \.self) { kind in
                field(info.vehicle(kind).name, info.vehicle(kind).name, binding(\.vehicles, kind.rawValue))
            }
        } header: {
            Text(tr("Rename vehicles (optional)")).accessibilityAddTraits(.isHeader)
        }
    }

    private func binding(_ path: WritableKeyPath<CustomWorld, [String: String]>, _ key: String) -> Binding<String> {
        Binding(get: { world[keyPath: path][key] ?? "" },
                set: { world[keyPath: path][key] = String($0.prefix(CustomWorld.maxLength)) })
    }

    private func field(_ label: String, _ placeholder: String, _ text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .textInputAutocapitalization(.never)
            .accessibilityLabel(label)
            .accessibilityHint(text.wrappedValue.isEmpty ? tr("Empty keeps \(placeholder).") : "")
    }
}

/// Make a new town in a world of your own.
struct CustomWorldView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var base: ThemeID = .city
    @State private var townName = ""
    @State private var world = CustomWorld()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(tr("Make a world that's all yours. First pick a world to start from: it sets the music, the sounds and the kinds of buildings. Then give everything your own names. You can change the names later in Settings."))
                }
                Section {
                    Picker(tr("Start from"), selection: $base) {
                        ForEach(ThemeID.allCases) { Text(Themes.info($0).name).tag($0) }
                    }
                    Text(Themes.info(base).tagline).foregroundStyle(.secondary)
                } header: {
                    Text(tr("Start from")).accessibilityAddTraits(.isHeader)
                }
                Section {
                    TextField(Themes.info(base).defaultTownName, text: $townName)
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel(tr("Town name"))
                        .accessibilityHint(tr("Leave it empty to use \(Themes.info(base).defaultTownName)."))
                } header: {
                    Text(tr("Name your town")).accessibilityAddTraits(.isHeader)
                }
                WorldNameFields(world: $world, base: base)
                Section {
                    Button(tr("Start building")) {
                        dismiss()
                        store.start(base, townName: townName, custom: world)
                    }
                    .font(.headline)
                }
            }
            .navigationTitle(tr("Make your own world"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Back")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("Start")) {
                        dismiss()
                        store.start(base, townName: townName, custom: world)
                    }
                }
            }
        }
    }
}

/// Settings: rename things in the town you're playing.
struct RenameWorldView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var world = CustomWorld()
    @State private var loaded = false

    var body: some View {
        Form {
            if let g = store.game {
                Section {
                    Text(tr("Give \(g.townName)'s world your own names. Music and sounds stay the same as \(Themes.info(g.theme).name)."))
                }
                WorldNameFields(world: $world, base: g.theme)
                Section {
                    Button(tr("Save names")) {
                        store.renameWorld(world)
                        dismiss()
                    }
                    .font(.headline)
                    Button(tr("Go back to the \(Themes.info(g.theme).name) names"), role: .destructive) {
                        world = CustomWorld()
                        store.renameWorld(world)
                        dismiss()
                    }
                }
            }
        }
        .navigationTitle(tr("Rename your world"))
        .onAppear {
            guard !loaded else { return }
            loaded = true
            world = store.game?.custom ?? CustomWorld()
        }
    }
}
