import SwiftUI

struct SettingsTab: View {
    @EnvironmentObject var store: GameStore
    @State private var confirmRestart = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle("Music", isOn: $store.musicOn)
                    Slider(value: $store.musicVolume, in: 0...1, step: 0.05) {
                        Text("Music volume")
                    }
                    .accessibilityValue("\(Int(store.musicVolume * 100)) percent")
                    .disabled(!store.musicOn)
                    Toggle("Sound effects", isOn: $store.soundsOn)
                    Toggle("Vibration", isOn: $store.hapticsOn)
                } header: {
                    Text("Sound").accessibilityAddTraits(.isHeader)
                }
                Section {
                    Toggle("Read all the news when a day ends", isOn: $store.readNews)
                } header: {
                    Text("Speech").accessibilityAddTraits(.isHeader)
                } footer: {
                    Text("When off, VoiceOver only reads the short summary. The full news is always on the Town tab.")
                }
                Section {
                    NavigationLink("How to play") { HelpView() }
                    NavigationLink("Credits") { CreditsView() }
                    Button("Switch world") { store.leaveToMenu() }
                    Button("Start this world over", role: .destructive) { confirmRestart = true }
                }
            }
            .textCase(nil)
            .navigationTitle("Settings")
            .endDayToolbar()
            .confirmationDialog("Start over?", isPresented: $confirmRestart, titleVisibility: .visible) {
                Button("Delete my town", role: .destructive) {
                    if let t = store.game?.theme { store.deleteSave(t) }
                }
                Button("Keep my town", role: .cancel) {}
            } message: {
                Text("Your town in this world will be gone for good. Towns in other worlds stay.")
            }
        }
    }
}

struct HelpView: View {
    var body: some View {
        List {
            section("The goal", [
                "Grow your town from a few people into a big, happy place, then build its great landmark to win.",
                "Every world plays the same way. Only the names, music and stories change.",
            ])
            section("Days", [
                "Nothing happens until you end the day, so take all the time you need.",
                "End the day with the End day button, or two-finger double-tap anywhere with VoiceOver.",
                "Overnight, workers make things, everyone eats, people move in or out, and buildings get closer to finished.",
                "Then VoiceOver reads the news. The Town tab always shows it too.",
            ])
            section("People", [
                "New people move in when there are free homes, enough food, and the town is happy enough.",
                "Everyone works if there is a job. Food and power jobs are filled first.",
                "Parks, health buildings, buses and fun events make people happier. Hunger, power cuts, full homes and no jobs make them sadder.",
                "Each time your town grows to a new level, you get a gift, more land, and new things to build. The town keeps growing even after you build the landmark.",
            ])
            section("Building", [
                "The Build tab lists everything, with what it costs and what it does.",
                "If you build something by accident, open it on the Buildings tab and cancel it to get everything back.",
                "Upgrades make a building bigger and better, up to level 5. It keeps working while it is upgraded.",
                "Out of room? Buy more land on the Build tab. Each piece costs a bit more than the last.",
                "On the Buildings tab, swipe up or down on a building with VoiceOver for quick actions like Upgrade.",
            ])
            section("Vehicles", [
                "Vehicles need a garage building first. Some make people happier, some help farms and workshops, and some earn money.",
            ])
            section("Requests", [
                "Now and then someone in town asks for something. Do it for a reward. There is never a time limit. When they ask for a building, upgrading one counts too.",
            ])
        }
        .textCase(nil)
        .navigationTitle("How to play")
    }

    private func section(_ title: String, _ lines: [String]) -> some View {
        Section {
            ForEach(lines, id: \.self) { Text($0) }
        } header: {
            Text(title).accessibilityAddTraits(.isHeader)
        }
    }
}
