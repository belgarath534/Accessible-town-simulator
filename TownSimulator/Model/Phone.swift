import Foundation

/// One way to answer a text, and what it does.
struct PhoneReply: Codable, Equatable {
    var label: String
    var result: String
    var friendship = 0
    var bond = 0
    var relation = 0
    var stock = Resources()
    var happiness = 0
}

/// A text message on the mayor's phone.
struct PhoneText: Codable, Equatable, Identifiable {
    var id: Int
    var from: String
    var citizenID: Int?
    var kidID: Int?
    var fromNeighbor = false
    var day: Int
    var text: String
    var replies: [PhoneReply]
    var answer: Int?
    /// Seen by the player.
    var read = false

    var needsAnswer: Bool { answer == nil && !replies.isEmpty }
}

enum Phone {
    static let answerDays = 2
    static let keepDays = 6
    static let maxTexts = 12
}

extension GameState {
    var texts: [PhoneText] { phone ?? [] }
    var unreadTexts: Int { texts.filter { !$0.read }.count }
    var textsToAnswer: Int { texts.filter(\.needsAnswer).count }

    mutating func markTextsRead() {
        guard var list = phone, list.contains(where: { !$0.read }) else { return }
        for i in list.indices { list[i].read = true }
        phone = list
    }

    mutating func answerText(_ id: Int, _ index: Int) -> ActionResult {
        guard var list = phone, let i = list.firstIndex(where: { $0.id == id }) else { return ActionResult(ok: false, message: tr("That text is gone.")) }
        let t = list[i]
        guard t.needsAnswer, t.replies.indices.contains(index) else { return ActionResult(ok: false, message: tr("You already answered \(t.from).")) }
        let r = t.replies[index]
        let cost = Resources(coins: max(0, -r.stock.coins), food: max(0, -r.stock.food), materials: max(0, -r.stock.materials))
        guard stock.covers(cost) else { return ActionResult(ok: false, message: tr("You need \(info.describe(stock.shortfall(for: cost))) more for that.")) }
        stock = stock + r.stock
        if r.friendship != 0, let c = t.citizenID, citizen(c) != nil {
            change(c) { $0.friendship = min(100, max(0, $0.friendship + r.friendship)) }
        }
        if r.bond != 0, let k = t.kidID, kid(k) != nil { changeKid(k) { $0.bond = min(100, max(0, $0.bond + r.bond)) } }
        if r.relation != 0, var n = neighbor { n.relation = min(100, max(0, n.relation + r.relation)); neighbor = n }
        if r.happiness != 0 { modifiers.append(Modifier(text: tr("Mayor's texts"), happiness: r.happiness, daysLeft: 2)) }
        list[i].answer = index
        list[i].read = true
        phone = list
        let extra = r.stock.isZero ? "" : " (\(info.describe(r.stock, signed: true)))"
        return ActionResult(ok: true, message: tr("You texted \(t.from): \(r.label). \(r.result)\(extra)"))
    }

    private mutating func addText(_ t: PhoneText) {
        var list = phone ?? []
        list.append(t)
        phone = Array(list.suffix(Phone.maxTexts))
    }

    private mutating func newText(from c: Citizen, _ text: String, _ replies: [PhoneReply], day d: Int) {
        addText(PhoneText(id: nextID, from: c.name, citizenID: c.id, day: d, text: text, replies: replies))
        nextID += 1
    }

    /// Each day: old texts left unanswered sting a little, and new ones arrive.
    mutating func phoneDay(into report: inout DayReport) {
        let tomorrow = day + 1
        var list = phone ?? []
        var ignored: [String] = []
        for i in list.indices where list[i].needsAnswer && tomorrow - list[i].day >= Phone.answerDays {
            if let c = list[i].citizenID, citizen(c) != nil {
                change(c) { $0.friendship = max(0, $0.friendship - 3) }
                ignored.append(list[i].from)
            } else if let k = list[i].kidID, kid(k) != nil {
                changeKid(k) { $0.bond = max(0, $0.bond - 3) }
                ignored.append(list[i].from)
            }
            list[i].replies = []
        }
        list.removeAll { !$0.needsAnswer && tomorrow - $0.day > Phone.keepDays }
        phone = list
        if !ignored.isEmpty {
            let names = Array(Set(ignored)).sorted()
            report.lines.append(tr("You left \(names.joined(separator: tr(" and "))) on read. They noticed."))
        }
        guard phoneOn != false, day >= 2 else { return }
        let count = roll() < 0.5 ? 1 : (roll() < 0.6 ? 2 : 0)
        var arrived = 0
        for _ in 0..<count where incomingText(day: tomorrow) { arrived += 1 }
        if arrived > 0 {
            report.lines.append(arrived == 1 ? tr("Your phone buzzed: 1 new text. Read it on the Town tab, under Phone.") : tr("Your phone buzzed: \(arrived) new texts. Read them on the Town tab, under Phone."))
        }
    }

    /// Makes up one text that fits what's going on in town. Returns false if nobody had anything to say.
    private mutating func incomingText(day d: Int) -> Bool {
        let food = info.food, coins = info.coins
        let friends = people.filter { $0.romance != .partner && !$0.name.isEmpty }
        var options: [Int] = Array(0..<8)
        if partner != nil { options += [20, 21, 22] }
        if kids.contains(where: { stage($0) == .kid || stage($0) == .teen }) { options += [30, 31] }
        if rivalCitizen != nil { options.append(40) }
        if neighbor != nil { options.append(50) }
        if taxRate == .high { options.append(60) }
        if let left = foodDaysLeft(economy()), left <= 4 { options.append(61) }
        let pick = options[Int(roll() * Double(options.count)) % options.count]
        guard let c = friends.randomElementSeeded(&self) ?? people.first else { return false }

        switch pick {
        case 0:
            let other = people.filter { $0.id != c.id }.randomElementSeeded(&self)?.name ?? tr("someone")
            newText(from: c, tr("Did you hear \(other) has a crush on somebody?! Don't tell anyone I told you."), [
                PhoneReply(label: tr("No way! Tell me more"), result: tr("\(c.name) sends a long string of gossip and laughing faces."), friendship: 3),
                PhoneReply(label: tr("Let's not gossip"), result: tr("\(c.name): \"Fair. You're a good mayor.\""), friendship: 1),
            ], day: d)
        case 1:
            newText(from: c, tr("Mayor, there's a huge pothole on my street. My cart almost fell in!"), [
                PhoneReply(label: tr("I'll send someone today, 15 \(coins)"), result: tr("Fixed by lunchtime. \(c.name) is impressed."), friendship: 6, stock: Resources(coins: -15), happiness: 1),
                PhoneReply(label: tr("Hang in there, it's on the list"), result: tr("\(c.name): \"...okay.\""), friendship: -1),
            ], day: d)
        case 2:
            newText(from: c, tr("Want to grab lunch at the \(info.building(.restaurant).name) today?"), [
                PhoneReply(label: tr("Sure, my treat, 10 \(coins)"), result: tr("Great food, better company."), friendship: 7, stock: Resources(coins: -10)),
                PhoneReply(label: tr("Can't today, sorry"), result: tr("\(c.name): \"Next time!\""), friendship: -1),
            ], day: d)
        case 3:
            newText(from: c, tr("Just wanted to say thanks for being our mayor. That's all. Bye!"), [
                PhoneReply(label: tr("That means a lot"), result: tr("\(c.name) sends a smiley face."), friendship: 4),
                PhoneReply(label: tr("Thanks! Vote for me!"), result: tr("\(c.name): \"Ha. Maybe.\""), friendship: 1),
            ], day: d)
        case 4:
            newText(from: c, tr("Look at this! \(c.name) sent a photo of the sunset over \(townName)."), [
                PhoneReply(label: tr("Beautiful!"), result: tr("\(c.name) is glad you liked it."), friendship: 3),
                PhoneReply(label: tr("Send one back"), result: tr("You send a blurry photo of your lunch. \(c.name) laughs."), friendship: 4),
            ], day: d)
        case 5:
            addText(PhoneText(id: nextID, from: tr("Unknown number"), day: d, text: tr("hey is this the pizza place? i want 3 large ones"), replies: [
                PhoneReply(label: tr("Wrong number, but have a good day"), result: tr("\"oh sorry!! u too\"")),
                PhoneReply(label: tr("Yes. 3 large pizzas coming up."), result: tr("You have no pizza. You have no idea where they live. Somewhere, someone waits."), happiness: 1),
            ]))
            nextID += 1
        case 6:
            newText(from: c, tr("My \([tr("cousin"), tr("best friend"), tr("grandma"), tr("old roommate")][c.id % 4]) wants to move to \(townName). Is there room?"), [
                PhoneReply(label: tr("Tell them to come!"), result: tr("They're packing already."), friendship: 3),
                PhoneReply(label: tr("Not right now, we're full"), result: tr("\(c.name): \"Aw, okay.\""), friendship: -1),
            ], day: d)
        case 7:
            newText(from: c, tr("Random question. Is it true the mayor's office has a secret snack drawer?"), [
                PhoneReply(label: tr("Maybe. Come find out"), result: tr("\(c.name) shows up within ten minutes."), friendship: 5, stock: Resources(food: -3)),
                PhoneReply(label: tr("No comment"), result: tr("\(c.name): \"I knew it.\""), friendship: 1),
            ], day: d)
        case 20, 21, 22:
            guard let p = partner else { return false }
            let lines = [tr("Thinking about you. Dinner tonight?"),
                         tr("Can you pick up some \(food) on the way home?"),
                         tr("How's my favorite mayor doing today?")]
            let replies: [[PhoneReply]] = [
                [PhoneReply(label: tr("Can't wait"), result: tr("\(p.name) sends a heart."), friendship: 4),
                 PhoneReply(label: tr("Working late, sorry"), result: tr("\(p.name): \"...okay.\" One dot. That's bad."), friendship: -4)],
                [PhoneReply(label: tr("Already on it"), result: tr("You bring home extra. \(p.name) is delighted."), friendship: 4, stock: Resources(food: -5)),
                 PhoneReply(label: tr("Forgot, sorry!"), result: tr("\(p.name) sighs a very loud text sigh."), friendship: -2)],
                [PhoneReply(label: tr("Better now that you texted"), result: tr("\(p.name): \"Smooth. Very smooth.\""), friendship: 5),
                 PhoneReply(label: tr("Busy, talk later"), result: tr("\(p.name) sends a thumbs up. Just a thumbs up."), friendship: -2)],
            ]
            let k = pick - 20
            addText(PhoneText(id: nextID, from: p.name, citizenID: p.id, day: d, text: lines[k], replies: replies[k]))
            nextID += 1
        case 30, 31:
            guard let k = kids.filter({ stage($0) == .kid || stage($0) == .teen }).randomElementSeeded(&self) else { return false }
            let teen = stage(k) == .teen
            let text = pick == 30 ? tr("Can I have 10 \(coins) for a school trip? Please please please") : (teen ? tr("can i stay out late tonight. everyone else is") : tr("I drew you a picture! It's you being mayor. You have a cape."))
            let replies: [PhoneReply] = pick == 30
                ? [PhoneReply(label: tr("Of course"), result: tr("\(k.name) sends twenty hearts."), bond: 5, stock: Resources(coins: -10)),
                   PhoneReply(label: tr("Not this time"), result: tr("\(k.name): \"ugh fine\""), bond: -3)]
                : (teen ? [PhoneReply(label: tr("Home by nine"), result: tr("\(k.name): \"fine.\" But they're home by nine."), bond: 1),
                           PhoneReply(label: tr("Have fun, be safe"), result: tr("\(k.name) is shocked you said yes. In a good way."), bond: 4)]
                        : [PhoneReply(label: tr("I love it! Putting it on the fridge"), result: tr("\(k.name) is so proud."), bond: 6),
                           PhoneReply(label: tr("Nice"), result: tr("\(k.name) sends a sad face."), bond: -2)])
            addText(PhoneText(id: nextID, from: k.name, kidID: k.id, day: d, text: text, replies: replies))
            nextID += 1
        case 40:
            guard let r = rivalCitizen else { return false }
            newText(from: r, tr("Nice little town you've got. Shame my shop is still busier than all of yours."), [
                PhoneReply(label: tr("We'll see about that"), result: tr("\(r.name) sends a smirk."), friendship: -1),
                PhoneReply(label: tr("Want to talk it out over coffee?"), result: tr("\(r.name): \"...Maybe. Don't get your hopes up.\""), friendship: 4),
            ], day: d)
        case 50:
            guard let n = neighbor else { return false }
            addText(PhoneText(id: nextID, from: tr("\(n.mayor), mayor of \(n.name)"), fromNeighbor: true, day: d, text: tr("Hey neighbor! Everyone in \(n.name) says hi. Want to swap recipes sometime?"), replies: [
                PhoneReply(label: tr("Hi back! Absolutely"), result: tr("\(n.mayor) sends a recipe for \(food) pie."), relation: 3),
                PhoneReply(label: tr("Ours are top secret"), result: tr("\(n.mayor): \"Ha! Fair enough.\""), relation: -1),
            ]))
            nextID += 1
        case 60:
            newText(from: c, tr("Mayor, these high taxes are really hurting. Any chance they come down?"), [
                PhoneReply(label: tr("I'll think about it"), result: tr("\(c.name): \"Thank you for listening.\""), friendship: 1),
                PhoneReply(label: tr("Everyone has to pitch in"), result: tr("\(c.name) doesn't reply."), friendship: -3),
            ], day: d)
        case 61:
            newText(from: c, tr("Is there going to be enough \(food) this week? People are worried."), [
                PhoneReply(label: tr("Yes, I'm on it"), result: tr("\(c.name): \"Okay. Counting on you.\""), friendship: 1),
                PhoneReply(label: tr("Honestly, I'm not sure"), result: tr("\(c.name) appreciates the honesty, but now they're more worried."), friendship: 2, happiness: -1),
            ], day: d)
        default:
            return false
        }
        return true
    }
}
