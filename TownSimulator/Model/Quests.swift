import Foundation

/// A town story going on right now.
struct QuestProgress: Codable, Equatable {
    var id: String
    var step = 0
    var started: Int
    /// The resident the story is about.
    var resident: Int?
}

/// What a choice does. Negative resources are a cost you must be able to pay.
struct QuestEffect {
    var stock = Resources()
    var happiness = 0
    var friendship = 0
    var newcomers = 0
}

struct QuestChoice {
    var label: String
    var result: String
    var effect = QuestEffect()
    /// The next step, or nil when the story ends.
    var next: Int?
}

struct QuestStep {
    var text: String
    var choices: [QuestChoice]
}

struct Quest {
    var id: String
    var title: String
    /// nil for every world.
    var world: ThemeID?
    var needsResident = true
    var steps: [QuestStep]
}

/// Town stories. In the text, {town}, {people}, {coins}, {food}, {materials}, {hall} and {name} are filled in.
enum Quests {
    static let firstDay = 4
    static let gapDays = 4

    static func c(_ coins: Int = 0, _ food: Int = 0, _ materials: Int = 0) -> Resources { Resources(coins: coins, food: food, materials: materials) }

    static let all: [Quest] = [
        Quest(id: "traveler", title: tr("The tired traveler"), world: nil, needsResident: false, steps: [
            QuestStep(text: tr("A tired traveler knocks on your door. They've walked for days and ask for a place to stay the night."), choices: [
                QuestChoice(label: tr("Give them a room and a meal, 10 {food}"), result: tr("You set an extra plate at the table."), effect: QuestEffect(stock: c(0, -10)), next: 1),
                QuestChoice(label: tr("Point them to the road out of town"), result: tr("They thank you and walk on. You wonder where they were going.")),
            ]),
            QuestStep(text: tr("Over dinner, the traveler says they're a builder looking for a new home."), choices: [
                QuestChoice(label: tr("Ask them to stay in {town}"), result: tr("They stay! By morning they've fixed your squeaky door and started on a new roof for the school."), effect: QuestEffect(stock: c(0, 0, 30), happiness: 3, newcomers: 1)),
                QuestChoice(label: tr("Wish them well on their journey"), result: tr("Before leaving, they press a pouch into your hand, for your kindness."), effect: QuestEffect(stock: c(40))),
            ]),
        ]),
        Quest(id: "fence", title: tr("The fence fight"), world: nil, steps: [
            QuestStep(text: tr("{name} storms into your office. Their neighbor built a fence a little onto their yard, and now the two of them aren't speaking."), choices: [
                QuestChoice(label: tr("Side with {name}"), result: tr("{name} beams. The neighbor sulks for days."), effect: QuestEffect(happiness: -2, friendship: 8)),
                QuestChoice(label: tr("Bring them together to talk"), result: tr("You invite them both for tea."), next: 1),
                QuestChoice(label: tr("Tell them to sort it out themselves"), result: tr("{name} leaves grumbling."), effect: QuestEffect(friendship: -4)),
            ]),
            QuestStep(text: tr("Over tea, it turns out they both love gardening. They just never talked."), choices: [
                QuestChoice(label: tr("Suggest a shared garden where the fence is"), result: tr("They pull down the fence and plant a shared garden. The whole street loves it."), effect: QuestEffect(happiness: 4, friendship: 6)),
                QuestChoice(label: tr("Measure the yard and split it exactly in half"), result: tr("Fair and square. Nobody's thrilled, but nobody's mad."), effect: QuestEffect(friendship: 2)),
            ]),
        ]),
        Quest(id: "box", title: tr("The mystery box"), world: nil, needsResident: false, steps: [
            QuestStep(text: tr("A box shows up at the edge of {town} with a note: For the mayor. Do not shake."), choices: [
                QuestChoice(label: tr("Open it carefully"), result: tr("You lift the lid very, very slowly."), next: 1),
                QuestChoice(label: tr("Shake it"), result: tr("It was full of fireworks, and they all went off at once! The town loved the surprise show, but the repairs cost a bit."), effect: QuestEffect(stock: c(-30), happiness: 5)),
                QuestChoice(label: tr("Take it to the lost and found"), result: tr("Days later its owner picks it up, and leaves you a thank-you note with some money."), effect: QuestEffect(stock: c(25))),
            ]),
            QuestStep(text: tr("Inside is an old map of {town}, with an X drawn next to the old well."), choices: [
                QuestChoice(label: tr("Dig at the X, 20 {materials} for tools"), result: tr("Clunk! An old chest full of treasure!"), effect: QuestEffect(stock: c(150, 0, -20))),
                QuestChoice(label: tr("Frame the map for everyone to see"), result: tr("People line up to look at it and argue about what the X means."), effect: QuestEffect(happiness: 4)),
            ]),
        ]),
        Quest(id: "bakesale", title: tr("The bake sale"), world: nil, steps: [
            QuestStep(text: tr("{name} wants to hold a bake sale to raise money for the town, but needs ingredients."), choices: [
                QuestChoice(label: tr("Give them 15 {food}"), result: tr("{name} gets to baking right away."), effect: QuestEffect(stock: c(0, -15), friendship: 3), next: 1),
                QuestChoice(label: tr("Say not right now"), result: tr("{name} looks a little disappointed."), effect: QuestEffect(friendship: -3)),
            ]),
            QuestStep(text: tr("The bake sale is a hit! There's money left over. What should it go to?"), choices: [
                QuestChoice(label: tr("Keep it for the town"), result: tr("Into the town savings it goes."), effect: QuestEffect(stock: c(60))),
                QuestChoice(label: tr("Throw a little street party with it"), result: tr("Music, lights and leftover cake. What a night."), effect: QuestEffect(happiness: 6, friendship: 5)),
            ]),
        ]),
        Quest(id: "stray", title: tr("The little stray"), world: nil, steps: [
            QuestStep(text: tr("A small, scruffy animal keeps following {name} around town. Nobody knows whose it is."), choices: [
                QuestChoice(label: tr("Ask around for the owner"), result: tr("You put up signs all over town."), next: 1),
                QuestChoice(label: tr("Let {name} keep it"), result: tr("{name} names it Lucky and carries it everywhere."), effect: QuestEffect(happiness: 2, friendship: 8)),
            ]),
            QuestStep(text: tr("A little kid comes running: That's mine! I lost it a week ago!"), choices: [
                QuestChoice(label: tr("Give it back"), result: tr("The kid hugs it so tight. Everyone watching gets a little teary."), effect: QuestEffect(happiness: 4)),
                QuestChoice(label: tr("Give it back with a treat and a new collar, 10 {coins}"), result: tr("The kid can't stop smiling, and {name} is proud of you."), effect: QuestEffect(stock: c(-10), happiness: 6, friendship: 4)),
            ]),
        ]),
        Quest(id: "talent", title: tr("The talent show"), world: nil, steps: [
            QuestStep(text: tr("{name} asks if the town can hold a talent show."), choices: [
                QuestChoice(label: tr("Yes, and build a real stage, 25 {materials}"), result: tr("Hammers ring all week. The stage is ready."), effect: QuestEffect(stock: c(0, 0, -25)), next: 1),
                QuestChoice(label: tr("Keep it small, in the park"), result: tr("A sweet little show under the trees."), effect: QuestEffect(happiness: 3, friendship: 3)),
            ]),
            QuestStep(text: tr("Showtime! {name} is the last act, and they look very nervous."), choices: [
                QuestChoice(label: tr("Cheer the loudest"), result: tr("{name} hears you and nails it. Standing ovation!"), effect: QuestEffect(happiness: 5, friendship: 10)),
                QuestChoice(label: tr("Jump on stage and sing with them"), result: tr("You sing badly. Very badly. Everyone loves it."), effect: QuestEffect(happiness: 7, friendship: 12)),
            ]),
        ]),
        Quest(id: "chef", title: tr("The chef comes home"), world: nil, needsResident: false, steps: [
            QuestStep(text: tr("A letter arrives from a famous chef who grew up in {town}. They'd love to come back and open a restaurant."), choices: [
                QuestChoice(label: tr("Welcome them home with a party, 50 {coins}"), result: tr("Half the town shows up to the welcome party."), effect: QuestEffect(stock: c(-50), happiness: 2), next: 1),
                QuestChoice(label: tr("Politely say now isn't a good time"), result: tr("They write back that they understand. Maybe some day.")),
            ]),
            QuestStep(text: tr("The chef asks what should be first on the menu."), choices: [
                QuestChoice(label: tr("Something made with {food}"), result: tr("A {food} feast! There's so much left over, they give it to the town."), effect: QuestEffect(stock: c(0, 40), happiness: 3, newcomers: 1)),
                QuestChoice(label: tr("Whatever they love cooking most"), result: tr("It's their grandmother's recipe. People cry into their soup, in a good way."), effect: QuestEffect(happiness: 6, newcomers: 1)),
            ]),
        ]),
        Quest(id: "lights", title: tr("Lights out on the corner"), world: nil, steps: [
            QuestStep(text: tr("Late at night, every light on {name}'s street flickers and goes out. {name} calls you, worried."), choices: [
                QuestChoice(label: tr("Go check it yourself"), result: tr("You grab a flashlight and head out."), effect: QuestEffect(friendship: 3), next: 1),
                QuestChoice(label: tr("Send a worker in the morning"), result: tr("The street spends a dark, grumpy night."), effect: QuestEffect(happiness: -2, friendship: -2)),
            ]),
            QuestStep(text: tr("It's a raccoon. A raccoon chewed through the wire, and it looks very guilty."), choices: [
                QuestChoice(label: tr("Fix the wire and let it go, 15 {materials}"), result: tr("Lights back on, raccoon back in the woods."), effect: QuestEffect(stock: c(0, 0, -15), happiness: 3, friendship: 4)),
                QuestChoice(label: tr("Fix it and make the raccoon the town mascot, 15 {materials}"), result: tr("Meet Sparky, {town}'s official mascot. Kids love him."), effect: QuestEffect(stock: c(0, 0, -15), happiness: 6, friendship: 4)),
            ]),
        ]),
        Quest(id: "pumpkin", title: tr("The giant pumpkin"), world: .farm, steps: [
            QuestStep(text: tr("{name} grew the biggest pumpkin anyone has ever seen. The county fair is this weekend."), choices: [
                QuestChoice(label: tr("Rent a cart to take it to the fair, 20 {coins}"), result: tr("It takes six villagers to lift it onto the cart."), effect: QuestEffect(stock: c(-20)), next: 1),
                QuestChoice(label: tr("Make pumpkin pie for the whole village"), result: tr("Pie for everyone! The village smells like cinnamon for days."), effect: QuestEffect(happiness: 5, friendship: 4)),
            ]),
            QuestStep(text: tr("The judges walk around the pumpkin twice. Then a third time."), choices: [
                QuestChoice(label: tr("Wait nervously"), result: tr("First prize! {name} cries. You might cry too."), effect: QuestEffect(stock: c(120), happiness: 3, friendship: 10)),
                QuestChoice(label: tr("Tell the judges about all its hard work"), result: tr("First prize, and a special mention for the best speech!"), effect: QuestEffect(stock: c(120), happiness: 4, friendship: 12)),
            ]),
        ]),
        Quest(id: "signal", title: tr("A signal from deep space"), world: .space, needsResident: false, steps: [
            QuestStep(text: tr("The colony radio picks up a strange signal from deep space. It repeats every seven seconds."), choices: [
                QuestChoice(label: tr("Send a friendly reply"), result: tr("You type: Hello from {town}. Then you wait."), next: 1),
                QuestChoice(label: tr("Ignore it, probably an old satellite"), result: tr("The signal stops after a while. Was it a satellite? You'll never know.")),
            ]),
            QuestStep(text: tr("A reply! It's a tiny ship whose crew lost their way and is running low on supplies."), choices: [
                QuestChoice(label: tr("Send them supplies, 30 {food}"), result: tr("They send back rare crystals as thanks, and a crew member decides to stay."), effect: QuestEffect(stock: c(100, -30), happiness: 5, newcomers: 1)),
                QuestChoice(label: tr("Send them a map home"), result: tr("They find their way. Every year on this day, they send a thank-you message."), effect: QuestEffect(happiness: 4)),
            ]),
        ]),
        Quest(id: "musician", title: tr("The street musician"), world: .city, steps: [
            QuestStep(text: tr("{name} plays music at the bus stop every morning, and everybody loves it. Now a record label wants to sign them, but they'd have to move away."), choices: [
                QuestChoice(label: tr("Tell {name} to chase the dream"), result: tr("{name} goes, and sends back a signed album and some money for the city."), effect: QuestEffect(stock: c(30), happiness: 2, friendship: 10)),
                QuestChoice(label: tr("Offer {name} a weekly show at home, 40 {coins}"), result: tr("{name} stays! The weekly show is the hottest ticket in town."), effect: QuestEffect(stock: c(-40), happiness: 6, friendship: 8)),
            ]),
        ]),
        Quest(id: "shipwreck", title: tr("The sunken ship"), world: .ocean, needsResident: false, steps: [
            QuestStep(text: tr("Divers found an old sunken ship just past the reef."), choices: [
                QuestChoice(label: tr("Explore it, 20 {materials} for diving gear"), result: tr("You swim down into the dark hull."), effect: QuestEffect(stock: c(0, 0, -20)), next: 1),
                QuestChoice(label: tr("Leave it to the fish"), result: tr("It becomes the reef's newest neighborhood for fish."), effect: QuestEffect(happiness: 2)),
            ]),
            QuestStep(text: tr("Inside is a captain's chest, guarded by a very grumpy octopus."), choices: [
                QuestChoice(label: tr("Trade the octopus a shiny shell"), result: tr("The octopus takes the shell and lets you have the chest. Treasure!"), effect: QuestEffect(stock: c(140))),
                QuestChoice(label: tr("Let the octopus keep its treasure"), result: tr("The octopus waves goodbye. With all eight arms."), effect: QuestEffect(happiness: 5)),
            ]),
        ]),
        Quest(id: "ghost", title: tr("The ghost who wants to retire"), world: .haunted, needsResident: false, steps: [
            QuestStep(text: tr("A very polite ghost floats into your office. It has haunted the old mill for 200 years and would like to... retire."), choices: [
                QuestChoice(label: tr("Throw it a retirement party"), result: tr("You hang up streamers. The ghost is touched."), next: 1),
                QuestChoice(label: tr("Ask it to keep haunting, it's great for tourism"), result: tr("The ghost sighs, but agrees. Tourists love the spooky mill."), effect: QuestEffect(stock: c(60))),
            ]),
            QuestStep(text: tr("At the party, the ghost gives a speech. Everyone cries, even the gravedigger."), choices: [
                QuestChoice(label: tr("Give it a farewell gift"), result: tr("It floats off into the moonlight, finally at peace, holding your gift."), effect: QuestEffect(happiness: 6)),
                QuestChoice(label: tr("Offer it a quiet job at the library"), result: tr("Retirement, but with books. The ghost has never been happier."), effect: QuestEffect(happiness: 5, newcomers: 1)),
            ]),
        ]),
    ]

    static func quest(_ id: String) -> Quest? { all.first { $0.id == id } }
}

extension GameState {
    var activeQuest: Quest? { quest.flatMap { Quests.quest($0.id) } }

    func fillQuest(_ s: String) -> String {
        let name = quest?.resident.flatMap { citizen($0)?.name } ?? tr("a neighbor")
        return s.replacingOccurrences(of: "{town}", with: townName)
            .replacingOccurrences(of: "{people}", with: info.people)
            .replacingOccurrences(of: "{coins}", with: info.coins)
            .replacingOccurrences(of: "{food}", with: info.food)
            .replacingOccurrences(of: "{materials}", with: info.materials)
            .replacingOccurrences(of: "{hall}", with: info.building(.townHall).name)
            .replacingOccurrences(of: "{name}", with: name)
    }

    var questStep: QuestStep? {
        guard let q = activeQuest, let p = quest, p.step < q.steps.count else { return nil }
        return q.steps[p.step]
    }

    /// Pick a choice in the story going on.
    mutating func chooseQuest(_ index: Int) -> ActionResult {
        guard let q = activeQuest, let step = questStep, step.choices.indices.contains(index) else {
            return ActionResult(ok: false, message: tr("There's no story going on right now."))
        }
        let choice = step.choices[index]
        let e = choice.effect
        let cost = Resources(coins: max(0, -e.stock.coins), food: max(0, -e.stock.food), materials: max(0, -e.stock.materials))
        guard stock.covers(cost) else {
            return ActionResult(ok: false, message: tr("You need \(info.describe(stock.shortfall(for: cost))) more for that."))
        }
        stock = stock + e.stock
        if e.happiness != 0 { modifiers.append(Modifier(text: q.title, happiness: e.happiness, daysLeft: 3)) }
        if e.friendship != 0, let r = quest?.resident, citizen(r) != nil {
            change(r) { $0.friendship = min(100, max(0, $0.friendship + e.friendship)) }
        }
        if e.newcomers > 0 { population += e.newcomers }
        var line = fillQuest(choice.result)
        var changes: [String] = []
        if !e.stock.isZero { changes.append(info.describe(e.stock, signed: true)) }
        if e.newcomers > 0 { changes.append(tr("\(e.newcomers) new \(e.newcomers == 1 ? singular(info.people) : info.people)")) }
        if !changes.isEmpty { line += " (\(changes.joined(separator: ", ")))" }
        if let next = choice.next {
            quest?.step = next
            line += " " + fillQuest(q.steps[next].text)
        } else {
            questsDone = (questsDone ?? []) + [q.id]
            quest = nil
            nextQuestDay = day + Quests.gapDays
            line += tr(" The end.")
            if (questsDone ?? []).count >= 5 { grant(.storyteller) }
        }
        return ActionResult(ok: true, message: line)
    }

    /// Now and then a new story knocks on your door.
    mutating func questDay(into report: inout DayReport) {
        let tomorrow = day + 1
        guard quest == nil, tomorrow >= max(Quests.firstDay, nextQuestDay ?? 0), roll() < 0.35 else { return }
        let done = Set(questsDone ?? [])
        let fits = Quests.all.filter { ($0.world == nil || $0.world == theme) && (!$0.needsResident || !people.isEmpty) }
        let fresh = fits.filter { !done.contains($0.id) }
        let pool = fresh.isEmpty ? fits : fresh
        guard !pool.isEmpty else { return }
        let q = pool[Int(roll() * Double(pool.count)) % pool.count]
        let resident = q.needsResident ? people.filter { $0.romance != .partner && $0.yourKid != true }.randomElementSeeded(&self)?.id : nil
        if q.needsResident && resident == nil { return }
        quest = QuestProgress(id: q.id, started: tomorrow, resident: resident)
        report.lines.append(tr("A new town story: \(q.title). \(fillQuest(q.steps[0].text)) Answer it on the Town tab."))
    }
}
