import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: GameStore
    @State private var confirmRestart = false

    var body: some View {
        List {
                Section {
                    Picker(selection: $store.languageChoice) {
                        Text(tr("Same as my phone")).tag("auto")
                        ForEach(Language.allCases, id: \.self) { Text($0.nativeName).tag($0.rawValue) }
                    } label: {
                        Text(verbatim: "Language / Idioma")
                    }
                    Text(tr("Some text, like building names, switches fully the next time you open the game. Saved news stays in the language it was written in."))
                        .font(.footnote)
                } header: {
                    Text(verbatim: "Language / Idioma").accessibilityAddTraits(.isHeader)
                }
                Section {
                    Toggle(tr("Music"), isOn: $store.musicOn)
                    Slider(value: $store.musicVolume, in: 0...1, step: 0.05) {
                        Text(tr("Music volume"))
                    }
                    .accessibilityValue(tr("\(Int(store.musicVolume * 100)) percent"))
                    .disabled(!store.musicOn)
                    Toggle(tr("Sound effects"), isOn: $store.soundsOn)
                    Toggle(tr("Vibration"), isOn: $store.hapticsOn)
                    Toggle(tr("Building sounds"), isOn: $store.ambienceOn)
                        .accessibilityHint(tr("Background sounds when you go inside a building. The music gets quieter while you're inside."))
                    Slider(value: $store.ambienceVolume, in: 0...1, step: 0.05) {
                        Text(tr("Building sounds volume"))
                    }
                    .accessibilityValue(tr("\(Int(store.ambienceVolume * 100)) percent"))
                    .disabled(!store.ambienceOn)
                    Toggle(tr("Weather sounds on the Town tab"), isOn: $store.weatherSoundsOn)
                        .accessibilityHint(tr("Soft rain, wind, birds or thunder outside, depending on today's weather. Uses the building sounds volume."))
                        .disabled(!store.ambienceOn)
                } header: {
                    Text(tr("Sound")).accessibilityAddTraits(.isHeader)
                }
                Section {
                    Toggle(tr("Read all the news when a day ends"), isOn: $store.readNews)
                    Toggle(tr("Town radio"), isOn: $store.radioOn)
                        .accessibilityHint(tr("The news is read like a radio show, with a DJ saying hello and goodbye."))
                        .disabled(!store.readNews)
                } header: {
                    Text(tr("Speech")).accessibilityAddTraits(.isHeader)
                } footer: {
                    Text(tr("When off, VoiceOver only reads the short summary. The full news is always on the Town tab."))
                }
                Section {
                    Toggle(tr("Partner needs you moments"), isOn: $store.partnerPleasOn)
                        .accessibilityHint(tr("Your date or partner sometimes comes to you after a bad day, with good news, or because they miss you."))
                    Toggle(tr("Get upset when you stay away"), isOn: $store.missingYouOn)
                        .accessibilityHint(tr("If you don't see your date or partner for a week, they get upset."))
                    Toggle(tr("Seasons follow the real calendar"), isOn: $store.realSeasons)
                        .accessibilityHint(tr("On: the season in the game matches the real one, for the northern half of the world. Off: seasons change every 15 days in the game."))
                    Toggle(tr("Elections"), isOn: $store.electionsOn)
                        .accessibilityHint(tr("Every 30 days the town votes on whether to keep you as mayor."))
                    Toggle(tr("Disasters"), isOn: $store.disastersOn)
                        .accessibilityHint(tr("Now and then a fire, storm or other emergency hits a building, and you decide what to do."))
                    Toggle(tr("Phone texts"), isOn: $store.phoneOn)
                        .accessibilityHint(tr("People text you during the day. Texts you leave unanswered for 2 days upset the sender a little."))
                } header: {
                    Text(tr("Game")).accessibilityAddTraits(.isHeader)
                }
                Section {
                    NavigationLink(tr("Rename your world")) { RenameWorldView() }
                    NavigationLink(tr("How to play")) { HelpView() }
                    NavigationLink(tr("Credits")) { CreditsView() }
                    Button(tr("Switch town")) { store.leaveToMenu() }
                    Button(tr("Delete this town"), role: .destructive) { confirmRestart = true }
                }
            }
            .textCase(nil)
            .navigationTitle(tr("Settings"))
            .confirmationDialog(tr("Delete this town?"), isPresented: $confirmRestart, titleVisibility: .visible) {
                Button(tr("Delete my town"), role: .destructive) {
                    store.deleteCurrentTown()
                }
                Button(tr("Keep my town"), role: .cancel) {}
            } message: {
                Text(tr("This town will be gone for good. Your other towns stay."))
            }
    }
}

struct HelpView: View {
    var body: some View {
        List {
            section(tr("The goal"), [
                tr("Grow your town from a few people into a big, happy place, then build its great landmark to win."),
                tr("Every world plays the same way. Only the names, music and stories change."),
            ])
            section(tr("The tabs"), [
                tr("Town: today, the news, town stories, and the End day button."),
                tr("Town Hall: your office. Build, Your buildings, Vehicles, Money and taxes, Power and food, Jobs, and Laws and votes are all in here."),
                tr("People: everyone you know, your family, and parties."),
                tr("Home: your own house. Decorate the rooms, move up to a bigger house, look after your pet, and invite people over."),
            ])
            section(tr("Days"), [
                tr("Nothing happens until you end the day, so take all the time you need."),
                tr("End the day with the End day button, or two-finger double-tap anywhere with VoiceOver."),
                tr("Overnight, workers make things, everyone eats, people move in or out, and buildings get closer to finished."),
                tr("Then VoiceOver reads the news. The Town tab always shows it too."),
            ])
            section(tr("People"), [
                tr("New people move in when there are free homes, enough food, and the town is happy enough."),
                tr("Everyone works if there is a job. Food and power jobs are filled first."),
                tr("In the Town Hall, open Your buildings and enter any building to look inside and see who's there. Workplaces can add up to 3 shifts for more jobs, so people without work get hired without new buildings. Turn on Hire here first to fill a building before the rest."),
                tr("You can give residents you know a job in a building. Each one adds 5 percent to what it makes, up to 3. If the job fits their skills, like a teacher at a school or a chef at a restaurant, they add 15 percent instead. Their page says what they're best at."),
                tr("Parks, health buildings, buses and fun events make people happier. Hunger, power cuts, full homes and no jobs make them sadder."),
                tr("Each time your town grows to a new level, you get a gift, more land, and new things to build. The town keeps growing even after you build the landmark."),
            ])
            section(tr("Building"), [
                tr("Build, in the Town Hall, lists everything, with what it costs and what it does."),
                tr("If you build something by accident, open it in Your buildings, in the Town Hall, and cancel it to get everything back."),
                tr("Upgrades make a building bigger and better, up to level 5. It keeps working while it is upgraded."),
                tr("Some buildings do more when you open them in Your buildings, in the Town Hall: research at the school, trade at the shop, and festivals in the park."),
                tr("Out of room? Buy more land in the Town Hall, under Build. Each piece costs a bit more than the last."),
                tr("In Your buildings, in the Town Hall, swipe up or down on a building with VoiceOver for quick actions like Upgrade."),
            ])
            section(tr("People"), [
                tr("The People tab lists residents you can get to know. More arrive as your town grows."),
                tr("Open someone to talk. Pick what to say: ask how they are, ask about them, ask what the town needs, tell a joke, compliment them, or flirt once you're close."),
                tr("Each personality likes different things. Grumpy people hate jokes but love talking about the town. Shy people love compliments. Your first chat each day changes your friendship, so choose well."),
                tr("Ask about them to learn their hobby, favorite food, family, dream building and favorite place. Build their dream building for a big surprise. Their secret comes once you are good friends."),
                tr("Hang out once a day too: go for a walk, share a meal, or play a guessing game."),
                tr("Give gifts to make friends faster. Once you are friends, you learn their favorite gift, which counts the most."),
                tr("Good friends can be asked on a date. Pick where to go; their favorite place makes it extra special. After a few dates you can ask them to be your partner. You can be with one person at a time."),
                tr("Host a party from the Town or People tab. You pick the guest list: everyone, only friends, or just the people you like. The party has its own music. Dance with each guest, give a toast, serve food, play party games, or send a boring guest home. Friends you leave out may feel hurt, and your partner really wants an invite. You can host one every 3 days."),
                tr("Everyone has moods. Someone feeling down will tell you why if you ask what's wrong."),
                tr("The person you're dating or your partner sometimes needs you right now: a bad day, missing you, or good news to celebrate. Everything stops until you answer. Pick what fits their personality. Say no, or stay away for days, and they'll be upset with you. To make up, give a gift or spend time together, then say sorry. You can turn these moments off in Settings."),
                tr("Requests now come from real residents. Doing what they ask makes you closer."),
            ])
            section(tr("Seasons"), [
                tr("There are four seasons. Spring and summer grow more food, fall brings more building supplies, and winter grows less food and needs more power for heating."),
                tr("Each season brings its own events, like the flower festival, beach days, the harvest festival and snow days."),
                tr("By default the season matches the real calendar. You can make seasons pass in the game instead, in Settings."),
            ])
            section(tr("Big deliveries"), [
                tr("Go inside a shop or the airport to order a big delivery from another country, like coffee from Brazil or lumber from Canada. Different countries sell each day."),
                tr("You can have one delivery on the way, or two with an airport, which also makes them a day faster. Sometimes a country sends you a gift."),
            ])
            section(tr("Building sounds and achievements"), [
                tr("Each building has its own background sounds when you go inside. Turn them off or change the volume in Settings."),
                tr("Achievements are on the Town tab, under More. You'll hear a fanfare when you unlock one."),
            ])
            section(tr("Laws and elections"), [
                tr("Write a law in the Town Hall, under Laws and votes. Residents you know vote on it over 2 days. Once you build a town hall building, people take you more seriously when you ask for their vote."),
                tr("Each personality likes different laws, and people who like you are more likely to say yes. Your date or partner always votes with you, unless they're upset with you."),
                tr("Ask people for their vote, once each, inside the town hall or on their page. A lawyer costs money but nudges everyone toward yes."),
                tr("People who hate a law that passes may protest for a couple of days. You can cancel any law at the town hall."),
                tr("Every 30 days there's an election. Keep the town happy and make friends to win. If you lose, you get another chance, but it costs a quarter of your money, and your newest law gets thrown out. Elections can be turned off in Settings."),
            ])
            section(tr("Money and taxes"), [
                tr("In the Town Hall, Money and taxes shows where every coin comes from and goes each day."),
                tr("Set taxes to low, normal or high. Low taxes make people happier but bring in less. High taxes bring in half again as much, but people are less happy."),
                tr("Power and food shows what each building makes and uses, and how many days of food you have left. Jobs shows buildings short of workers; tap one to give it workers first."),
            ])
            section(tr("Your home"), [
                tr("The Home tab is your own house. Buy furniture and decorations for each room to make it cozier. Each world has a few special things of its own."),
                tr("Move up to a bigger house for new rooms: a garden, a kids' room and a home office."),
                tr("A cozy home brings your partner, kids and pet closer every day. A dream home is the talk of the town."),
                tr("Invite someone over once a day. They'll comment on your home, and you'll get closer. The cozier the home, the closer."),
            ])
            section(tr("Town stories"), [
                tr("Every few days, a town story starts: a lost traveler, a mystery box, a fence fight, and more. Each world has its own stories too."),
                tr("Stories show up on the Town tab. Pick what to do at each step. Your choices change how the story ends, and what you get."),
            ])
            section(tr("Your phone"), [
                tr("People text you: friends, your partner, your kids, even the mayor next door. Open Phone on the Town tab to read and answer."),
                tr("Each text has a couple of ways to answer, and some cost a little. Leave a text unanswered for 2 days and the sender notices. You can turn texts off in Settings."),
            ])
            section(tr("Court day"), [
                tr("Every so often two residents bring a case to you, like a goat that ate someone's laundry. Hear it in the Town Hall, under Court."),
                tr("Rule for one side, find a middle ground, or throw the case out. The winner loves you, the loser doesn't, and a middle ground keeps both fairly happy. Skip court for 3 days and both sides get annoyed. Your rulings end up in the newspaper."),
            ])
            section(tr("Your own world"), [
                tr("On the first screen, choose Make your own world. Pick a world to start from, which sets the music, sounds and kinds of buildings, then name everything yourself: the world, your people, money, food, materials, power, and any building or vehicle."),
                tr("Leave a box empty to keep the starting world's name. You can rename things any time in Settings, under Rename your world, even in a town that started from a ready-made world."),
            ])
            section(tr("Your family"), [
                tr("Once your partner loves you very much, you can talk about having a baby on their page. A baby takes 9 game months, which is 45 days, with news every month along the way. You can have up to 3 kids."),
                tr("Your family is at the top of the People tab. Play with your kids every day, read bedtime stories, help with homework once there's a school, and have family dinner together."),
                tr("Kids grow from babies to kids to teenagers, and after 40 days they're grown up and move into town as residents. Kids who studied a lot get jobs that fit the town. A grown-up kid might even run against you for mayor!"),
            ])
            section(tr("Emergencies"), [
                tr("Now and then a disaster hits a building: a fire, a storm, a flood, or something stranger, depending on the world. Everything stops so you can decide, one step at a time, with no clock."),
                tr("First, choose how to respond. Your emergency vehicle or fire station gives the best chance. Then choose who to save first. If the building is lost, rebuild it, repair it slowly for free, or clear it away."),
                tr("If nobody takes charge before the day ends, it goes badly. Disasters can be turned off in Settings."),
            ])
            section(tr("Holidays"), [
                tr("Holidays follow the real calendar: New Year, Valentine's Day, April Fools' Day, Midsummer, Halloween, the Harvest Feast and the winter holidays. If seasons pass in the game, holidays come around in the game's own year."),
                tr("On a holiday, celebrate on the Town tab, once each year. People will talk about it too."),
            ])
            section(tr("Your pet"), [
                tr("Adopt a pet on the Home tab. Each world has two kinds to choose from."),
                tr("Feed your pet every day, and pet them, walk them and teach them tricks. Your pet follows you into buildings, and people react to them."),
            ])
            section(tr("Weather"), [
                tr("Every day has its own weather, and the Town tab tells you tomorrow's too. Rain helps crops and fills museums and theaters, sun fills the stadium, wind spins your power makers, and snow and heat use more power."),
                tr("On the Town tab you hear the weather outside. Turn it off in Settings."),
            ])
            section(tr("Rivals and your neighbor"), [
                tr("Someone ambitious who doesn't like you may open a rival shop. It takes customers from yours, they spread gossip, and they'll run against you in the next election. Beat them with big sales, buy them out, or become friends and make peace."),
                tr("Once your town is big enough, a neighboring town appears. Visit, send gifts, trade with them for better deals than the market, and compete in a contest every 10 days. Get close enough and you can become sister towns."),
            ])
            section(tr("Every day"), [
                tr("There's a small challenge every day on the Town tab. Finish it for a reward. Finish several days in a row for a bonus every 5 days."),
                tr("Read the town newspaper on the Town tab: the headline, weather, gossip and funny ads. With the town radio on in Settings, a DJ reads you the news each morning."),
            ])
            section(tr("Your towns"), [
                tr("You can have as many towns as you like, in any world. Pick one from the menu, or start a new one. To delete a town, use its actions in the menu, or Settings."),
            ])
            section(tr("Vehicles"), [
                tr("Vehicles need a garage building first. Some make people happier, some help farms and workshops, and some earn money."),
            ])
            section(tr("Requests"), [
                tr("Now and then someone in town asks for something. Do it for a reward. There is never a time limit. When they ask for a building, upgrading one counts too."),
            ])
        }
        .textCase(nil)
        .navigationTitle(tr("How to play"))
    }

    private func section(_ title: String, _ lines: [String]) -> some View {
        Section {
            ForEach(lines, id: \.self) { Text($0) }
        } header: {
            Text(title).accessibilityAddTraits(.isHeader)
        }
    }
}
