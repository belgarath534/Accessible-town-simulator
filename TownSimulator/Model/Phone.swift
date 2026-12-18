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
        guard var list = phone, let i = list.firstIndex(where: { $0.id == id }) else { return ActionResult(ok: false, message: "That text is gone.") }
        let t = list[i]
        guard t.needsAnswer, t.replies.indices.contains(index) else { return ActionResult(ok: false, message: "You already answered \(t.from).") }
        let r = t.replies[index]
        let cost = Resources(coins: max(0, -r.stock.coins), food: max(0, -r.stock.food), materials: max(0, -r.stock.materials))
        guard stock.covers(cost) else { return ActionResult(ok: false, message: "You need \(info.describe(stock.shortfall(for: cost))) more for that.") }
        stock = stock + r.stock
        if r.friendship != 0, let c = t.citizenID, citizen(c) != nil {
            change(c) { $0.friendship = min(100, max(0, $0.friendship + r.friendship)) }
        }
        if r.bond != 0, let k = t.kidID, kid(k) != nil { changeKid(k) { $0.bond = min(100, max(0, $0.bond + r.bond)) } }
        if r.relation != 0, var n = neighbor { n.relation = min(100, max(0, n.relation + r.relation)); neighbor = n }
        if r.happiness != 0 { modifiers.append(Modifier(text: "Mayor's texts", happiness: r.happiness, daysLeft: 2)) }
        list[i].answer = index
        list[i].read = true
        phone = list
        let extra = r.stock.isZero ? "" : " (\(info.describe(r.stock, signed: true)))"
        return ActionResult(ok: true, message: "You texted \(t.from): \(r.label). \(r.result)\(extra)")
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
            report.lines.append("You left \(names.joined(separator: " and ")) on read. They noticed.")
        }
        guard phoneOn != false, day >= 2 else { return }
        let count = roll() < 0.5 ? 1 : (roll() < 0.6 ? 2 : 0)
        var arrived = 0
        for _ in 0..<count where incomingText(day: tomorrow) { arrived += 1 }
        if arrived > 0 {
            report.lines.append(arrived == 1 ? "Your phone buzzed: 1 new text. Read it on the Town tab, under Phone." : "Your phone buzzed: \(arrived) new texts. Read them on the Town tab, under Phone.")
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
            let other = people.filter { $0.id != c.id }.randomElementSeeded(&self)?.name ?? "someone"
            newText(from: c, "Did you hear \(other) has a crush on somebody?! Don't tell anyone I told you.", [
                PhoneReply(label: "No way! Tell me more", result: "\(c.name) sends a long string of gossip and laughing faces.", friendship: 3),
                PhoneReply(label: "Let's not gossip", result: "\(c.name): \"Fair. You're a good mayor.\"", friendship: 1),
            ], day: d)
        case 1:
            newText(from: c, "Mayor, there's a huge pothole on my street. My cart almost fell in!", [
                PhoneReply(label: "I'll send someone today, 15 \(coins)", result: "Fixed by lunchtime. \(c.name) is impressed.", friendship: 6, stock: Resources(coins: -15), happiness: 1),
                PhoneReply(label: "Hang in there, it's on the list", result: "\(c.name): \"...okay.\"", friendship: -1),
            ], day: d)
        case 2:
            newText(from: c, "Want to grab lunch at the \(info.building(.restaurant).name) today?", [
                PhoneReply(label: "Sure, my treat, 10 \(coins)", result: "Great food, better company.", friendship: 7, stock: Resources(coins: -10)),
                PhoneReply(label: "Can't today, sorry", result: "\(c.name): \"Next time!\"", friendship: -1),
            ], day: d)
        case 3:
            newText(from: c, "Just wanted to say thanks for being our mayor. That's all. Bye!", [
                PhoneReply(label: "That means a lot", result: "\(c.name) sends a smiley face.", friendship: 4),
                PhoneReply(label: "Thanks! Vote for me!", result: "\(c.name): \"Ha. Maybe.\"", friendship: 1),
            ], day: d)
        case 4:
            newText(from: c, "Look at this! \(c.name) sent a photo of the sunset over \(townName).", [
                PhoneReply(label: "Beautiful!", result: "\(c.name) is glad you liked it.", friendship: 3),
                PhoneReply(label: "Send one back", result: "You send a blurry photo of your lunch. \(c.name) laughs.", friendship: 4),
            ], day: d)
        case 5:
            addText(PhoneText(id: nextID, from: "Unknown number", day: d, text: "hey is this the pizza place? i want 3 large ones", replies: [
                PhoneReply(label: "Wrong number, but have a good day", result: "\"oh sorry!! u too\""),
                PhoneReply(label: "Yes. 3 large pizzas coming up.", result: "You have no pizza. You have no idea where they live. Somewhere, someone waits.", happiness: 1),
            ]))
            nextID += 1
        case 6:
            newText(from: c, "My \(["cousin", "best friend", "grandma", "old roommate"][c.id % 4]) wants to move to \(townName). Is there room?", [
                PhoneReply(label: "Tell them to come!", result: "They're packing already.", friendship: 3),
                PhoneReply(label: "Not right now, we're full", result: "\(c.name): \"Aw, okay.\"", friendship: -1),
            ], day: d)
        case 7:
            newText(from: c, "Random question. Is it true the mayor's office has a secret snack drawer?", [
                PhoneReply(label: "Maybe. Come find out", result: "\(c.name) shows up within ten minutes.", friendship: 5, stock: Resources(food: -3)),
                PhoneReply(label: "No comment", result: "\(c.name): \"I knew it.\"", friendship: 1),
            ], day: d)
        case 20, 21, 22:
            guard let p = partner else { return false }
            let lines = ["Thinking about you. Dinner tonight?",
                         "Can you pick up some \(food) on the way home?",
                         "How's my favorite mayor doing today?"]
            let replies: [[PhoneReply]] = [
                [PhoneReply(label: "Can't wait", result: "\(p.name) sends a heart.", friendship: 4),
                 PhoneReply(label: "Working late, sorry", result: "\(p.name): \"...okay.\" One dot. That's bad.", friendship: -4)],
                [PhoneReply(label: "Already on it", result: "You bring home extra. \(p.name) is delighted.", friendship: 4, stock: Resources(food: -5)),
                 PhoneReply(label: "Forgot, sorry!", result: "\(p.name) sighs a very loud text sigh.", friendship: -2)],
                [PhoneReply(label: "Better now that you texted", result: "\(p.name): \"Smooth. Very smooth.\"", friendship: 5),
                 PhoneReply(label: "Busy, talk later", result: "\(p.name) sends a thumbs up. Just a thumbs up.", friendship: -2)],
            ]
            let k = pick - 20
            addText(PhoneText(id: nextID, from: p.name, citizenID: p.id, day: d, text: lines[k], replies: replies[k]))
            nextID += 1
        case 30, 31:
            guard let k = kids.filter({ stage($0) == .kid || stage($0) == .teen }).randomElementSeeded(&self) else { return false }
            let teen = stage(k) == .teen
            let text = pick == 30 ? "Can I have 10 \(coins) for a school trip? Please please please" : (teen ? "can i stay out late tonight. everyone else is" : "I drew you a picture! It's you being mayor. You have a cape.")
            let replies: [PhoneReply] = pick == 30
                ? [PhoneReply(label: "Of course", result: "\(k.name) sends twenty hearts.", bond: 5, stock: Resources(coins: -10)),
                   PhoneReply(label: "Not this time", result: "\(k.name): \"ugh fine\"", bond: -3)]
                : (teen ? [PhoneReply(label: "Home by nine", result: "\(k.name): \"fine.\" But they're home by nine.", bond: 1),
                           PhoneReply(label: "Have fun, be safe", result: "\(k.name) is shocked you said yes. In a good way.", bond: 4)]
                        : [PhoneReply(label: "I love it! Putting it on the fridge", result: "\(k.name) is so proud.", bond: 6),
                           PhoneReply(label: "Nice", result: "\(k.name) sends a sad face.", bond: -2)])
            addText(PhoneText(id: nextID, from: k.name, kidID: k.id, day: d, text: text, replies: replies))
            nextID += 1
        case 40:
            guard let r = rivalCitizen else { return false }
            newText(from: r, "Nice little town you've got. Shame my shop is still busier than all of yours.", [
                PhoneReply(label: "We'll see about that", result: "\(r.name) sends a smirk.", friendship: -1),
                PhoneReply(label: "Want to talk it out over coffee?", result: "\(r.name): \"...Maybe. Don't get your hopes up.\"", friendship: 4),
            ], day: d)
        case 50:
            guard let n = neighbor else { return false }
            addText(PhoneText(id: nextID, from: "\(n.mayor), mayor of \(n.name)", fromNeighbor: true, day: d, text: "Hey neighbor! Everyone in \(n.name) says hi. Want to swap recipes sometime?", replies: [
                PhoneReply(label: "Hi back! Absolutely", result: "\(n.mayor) sends a recipe for \(food) pie.", relation: 3),
                PhoneReply(label: "Ours are top secret", result: "\(n.mayor): \"Ha! Fair enough.\"", relation: -1),
            ]))
            nextID += 1
        case 60:
            newText(from: c, "Mayor, these high taxes are really hurting. Any chance they come down?", [
                PhoneReply(label: "I'll think about it", result: "\(c.name): \"Thank you for listening.\"", friendship: 1),
                PhoneReply(label: "Everyone has to pitch in", result: "\(c.name) doesn't reply.", friendship: -3),
            ], day: d)
        case 61:
            newText(from: c, "Is there going to be enough \(food) this week? People are worried.", [
                PhoneReply(label: "Yes, I'm on it", result: "\(c.name): \"Okay. Counting on you.\"", friendship: 1),
                PhoneReply(label: "Honestly, I'm not sure", result: "\(c.name) appreciates the honesty, but now they're more worried.", friendship: 2, happiness: -1),
            ], day: d)
        default:
            return false
        }
        return true
    }
}
