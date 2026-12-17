import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: GameStore
    @State private var confirmRestart = false

    var body: some View {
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
                    Toggle("Building sounds", isOn: $store.ambienceOn)
                        .accessibilityHint("Background sounds when you go inside a building. The music gets quieter while you're inside.")
                    Slider(value: $store.ambienceVolume, in: 0...1, step: 0.05) {
                        Text("Building sounds volume")
                    }
                    .accessibilityValue("\(Int(store.ambienceVolume * 100)) percent")
                    .disabled(!store.ambienceOn)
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
                    Toggle("Partner needs you moments", isOn: $store.partnerPleasOn)
                        .accessibilityHint("Your date or partner sometimes comes to you after a bad day, with good news, or because they miss you.")
                    Toggle("Get upset when you stay away", isOn: $store.missingYouOn)
                        .accessibilityHint("If you don't see your date or partner for a week, they get upset.")
                    Toggle("Seasons follow the real calendar", isOn: $store.realSeasons)
                        .accessibilityHint("On: the season in the game matches the real one, for the northern half of the world. Off: seasons change every 15 days in the game.")
                    Toggle("Elections", isOn: $store.electionsOn)
                        .accessibilityHint("Every 30 days the town votes on whether to keep you as mayor.")
                } header: {
                    Text("Game").accessibilityAddTraits(.isHeader)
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
                "Enter any building on the Buildings tab to look inside and see who's there. Workplaces can add up to 3 shifts for more jobs, so people without work get hired without new buildings. Turn on Hire here first to fill a building before the rest.",
                "You can give residents you know a job in a building. Each one adds 5 percent to what it makes, up to 3.",
                "Parks, health buildings, buses and fun events make people happier. Hunger, power cuts, full homes and no jobs make them sadder.",
                "Each time your town grows to a new level, you get a gift, more land, and new things to build. The town keeps growing even after you build the landmark.",
            ])
            section("Building", [
                "The Build tab lists everything, with what it costs and what it does.",
                "If you build something by accident, open it on the Buildings tab and cancel it to get everything back.",
                "Upgrades make a building bigger and better, up to level 5. It keeps working while it is upgraded.",
                "Some buildings do more when you open them on the Buildings tab: research at the school, trade at the shop, and festivals in the park.",
                "Out of room? Buy more land on the Build tab. Each piece costs a bit more than the last.",
                "On the Buildings tab, swipe up or down on a building with VoiceOver for quick actions like Upgrade.",
            ])
            section("People", [
                "The People tab lists residents you can get to know. More arrive as your town grows.",
                "Open someone to talk. Pick what to say: ask how they are, ask about them, ask what the town needs, tell a joke, compliment them, or flirt once you're close.",
                "Each personality likes different things. Grumpy people hate jokes but love talking about the town. Shy people love compliments. Your first chat each day changes your friendship, so choose well.",
                "Ask about them to learn their hobby, favorite food, family, dream building and favorite place. Build their dream building for a big surprise. Their secret comes once you are good friends.",
                "Hang out once a day too: go for a walk, share a meal, or play a guessing game.",
                "Give gifts to make friends faster. Once you are friends, you learn their favorite gift, which counts the most.",
                "Good friends can be asked on a date. Pick where to go; their favorite place makes it extra special. After a few dates you can ask them to be your partner. You can be with one person at a time.",
                "Host a party from the Town or People tab. You pick the guest list: everyone, only friends, or just the people you like. The party has its own music. Dance with each guest, give a toast, serve food, play party games, or send a boring guest home. Friends you leave out may feel hurt, and your partner really wants an invite. You can host one every 3 days.",
                "Everyone has moods. Someone feeling down will tell you why if you ask what's wrong.",
                "The person you're dating or your partner sometimes needs you right now: a bad day, missing you, or good news to celebrate. Everything stops until you answer. Pick what fits their personality. Say no, or stay away for days, and they'll be upset with you. To make up, give a gift or spend time together, then say sorry. You can turn these moments off in Settings.",
                "Requests now come from real residents. Doing what they ask makes you closer.",
            ])
            section("Seasons", [
                "There are four seasons. Spring and summer grow more food, fall brings more building supplies, and winter grows less food and needs more power for heating.",
                "Each season brings its own events, like the flower festival, beach days, the harvest festival and snow days.",
                "By default the season matches the real calendar. You can make seasons pass in the game instead, in Settings.",
            ])
            section("Big deliveries", [
                "Go inside a shop or the airport to order a big delivery from another country, like coffee from Brazil or lumber from Canada. Different countries sell each day.",
                "You can have one delivery on the way, or two with an airport, which also makes them a day faster. Sometimes a country sends you a gift.",
            ])
            section("Building sounds and achievements", [
                "Each building has its own background sounds when you go inside. Turn them off or change the volume in Settings.",
                "Achievements are on the Town tab, under More. You'll hear a fanfare when you unlock one.",
            ])
            section("Laws and elections", [
                "Build a town hall, then go inside to write a law. Residents you know vote on it over 2 days.",
                "Each personality likes different laws, and people who like you are more likely to say yes. Your date or partner always votes with you, unless they're upset with you.",
                "Ask people for their vote, once each, inside the town hall or on their page. A lawyer costs money but nudges everyone toward yes.",
                "People who hate a law that passes may protest for a couple of days. You can cancel any law at the town hall.",
                "Every 30 days there's an election. Keep the town happy and make friends to win. If you lose, you get another chance, but it costs a quarter of your money, and your newest law gets thrown out. Elections can be turned off in Settings.",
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
