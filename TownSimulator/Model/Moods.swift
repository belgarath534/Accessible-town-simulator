import Foundation

/// How someone feels today.
enum Mood: String, Codable {
    case great, good, okay, down, upset

    var word: String {
        switch self {
        case .great: return tr("in a great mood")
        case .good: return tr("happy")
        case .okay: return tr("doing okay")
        case .down: return tr("feeling down")
        case .upset: return tr("upset with you")
        }
    }
}

/// When the person you love needs you, right now.
struct Plea: Codable, Equatable {
    enum Kind: String, Codable { case badDay, missedYou, goodNews }
    var citizenID: Int
    var kind: Kind
    var day: Int
    var text: String
}

enum Response: String, CaseIterable, Identifiable {
    case hug, listen, laugh, takeOut, celebrate
    var id: String { rawValue }

    func label(_ name: String) -> String {
        switch self {
        case .hug: return tr("Hug \(name) and hold on")
        case .listen: return tr("Sit down and listen")
        case .laugh: return tr("Try to make \(name) laugh")
        case .takeOut: return tr("Drop everything and take \(name) out, \(Social.dateCost)")
        case .celebrate: return tr("Celebrate together, \(Social.dateCost)")
        }
    }
}

extension GameState {
    func mood(_ c: Citizen) -> Mood { c.mood ?? .okay }

    /// Days since you last talked, hung out or went on a date.
    func daysApart(_ c: Citizen) -> Int {
        day - max(c.lastTalk, c.lastHangout ?? 0, c.lastDate, c.joinedDay)
    }

    func holdsGrudge(_ c: Citizen) -> Bool { (c.grudgeUntil ?? 0) >= day }

    // MARK: - The plea

    var activePlea: Plea? {
        guard let p = plea, p.day == day, citizen(p.citizenID) != nil else { return nil }
        return p
    }

    func responses(for p: Plea) -> [Response] {
        p.kind == .goodNews ? [.celebrate, .hug, .listen, .laugh] : [.hug, .listen, .laugh, .takeOut]
    }

    /// How well an answer fits: 2 is just right, 1 is fine, 0 misses.
    private func fit(_ r: Response, _ c: Citizen, _ kind: Plea.Kind) -> Int {
        if kind == .goodNews {
            switch r {
            case .celebrate: return 2
            case .hug: return 1
            case .listen: return c.personality == .ambitious ? 2 : 1
            case .laugh: return c.personality == .cheerful ? 1 : 0
            case .takeOut: return 2
            }
        }
        switch (r, c.personality) {
        case (.hug, .shy), (.hug, .dreamy), (.hug, .cheerful): return 2
        case (.listen, .grumpy), (.listen, .ambitious), (.listen, .shy): return 2
        case (.laugh, .cheerful): return 2
        case (.laugh, .grumpy), (.laugh, .shy): return 0
        case (.takeOut, .dreamy), (.takeOut, .ambitious): return 2
        case (.takeOut, _): return 1
        case (.hug, _), (.listen, _): return 1
        default: return 0
        }
    }

    mutating func answerPlea(_ r: Response) -> ActionResult {
        guard let p = activePlea, let c = citizen(p.citizenID) else { return ActionResult(ok: false, message: tr("Nobody needs you right now.")) }
        let today = day
        if r == .takeOut || r == .celebrate {
            guard stock.coins >= Social.dateCost else { return ActionResult(ok: false, message: tr("That costs \(Social.dateCost) \(info.coins). Try something else.")) }
            stock.coins -= Social.dateCost
        }
        let score = fit(r, c, p.kind)
        plea = nil
        let gain = [2, 7, 12][score]
        let newMood: Mood = [.okay, .good, .great][score]
        change(c.id) {
            $0.friendship += gain
            $0.mood = newMood
            $0.lastTalk = today
            $0.grudgeUntil = nil
            if r == .takeOut || r == .celebrate { $0.dates += 1; $0.lastDate = today }
        }
        let did: String
        switch r {
        case .hug: did = tr("You wrap \(c.name) in a big hug.")
        case .listen: did = tr("You sit down with \(c.name) and just listen.")
        case .laugh: did = tr("You do your silliest voice to make \(c.name) laugh.")
        case .takeOut: did = tr("You drop everything and take \(c.name) out for the evening.")
        case .celebrate: did = tr("You take \(c.name) out to celebrate. Music, food, the works.")
        }
        let reply: String
        switch score {
        case 2: reply = tr("\(c.name): You always know exactly what I need. I love you.")
        case 1: reply = tr("\(c.name): Thank you. I feel better already.")
        default: reply = tr("\(c.name): Heh... thanks. I think I just needed something else. But you came, and that matters.")
        }
        return ActionResult(ok: true, message: "\(did) \(reply)")
    }

    /// Saying no, or not showing up at all. You're cooked.
    mutating func ignorePlea() -> ActionResult {
        guard let p = activePlea, let c = citizen(p.citizenID) else { return ActionResult(ok: false, message: tr("Nobody needs you right now.")) }
        plea = nil
        let until = day + 3
        let hurt = p.kind == .goodNews ? 8 : 15
        change(c.id) { $0.friendship -= hurt; $0.mood = .upset; $0.grudgeUntil = until }
        let line = p.kind == .goodNews
            ? tr("\(c.name)'s smile fades. Oh. Okay. I guess you're busy. They walk away.")
            : tr("\(c.name) looks at you for a long moment, then leaves without a word. That's going to cost you.")
        return ActionResult(ok: true, message: tr("\(line) \(c.name) is upset with you now. Say sorry, and show them you mean it."))
    }

    // MARK: - Making up

    func canApologize(_ c: Citizen) -> Bool { holdsGrudge(c) || mood(c) == .upset }

    mutating func apologize(_ id: Int) -> ActionResult {
        guard let c = citizen(id), canApologize(c) else { return ActionResult(ok: false, message: tr("There's nothing to be sorry for.")) }
        let today = day
        let showedIt = c.lastGift == day || c.lastHangout == day || c.lastDate == day
        if !showedIt {
            return ActionResult(ok: false, message: tr("\(c.name): Words are easy. Show me you mean it. Maybe a gift, or some time together today."))
        }
        change(id) { $0.grudgeUntil = nil; $0.mood = .okay; $0.friendship += 4; $0.lastTalk = today }
        grant(.makingUp)
        return ActionResult(ok: true, message: tr("\(c.name) sighs, then smiles a little. Okay. I forgive you. Just don't do that again."))
    }

    /// Asking someone who's down what's wrong.
    mutating func cheerUp(_ id: Int) -> ActionResult {
        guard let c = citizen(id), mood(c) == .down else { return ActionResult(ok: false, message: tr("They seem fine today.")) }
        let today = day
        let reason = c.moodReason ?? tr("It's just one of those days.")
        let gain = c.lastTalk == day ? 0 : 6
        change(id) { $0.mood = .okay; $0.friendship += gain; $0.lastTalk = today }
        return ActionResult(ok: true, message: tr("\(c.name): \(reason) ...Thanks for asking. Really. I feel a bit better."))
    }

    // MARK: - Each night

    mutating func moodDay(into report: inout DayReport) {
        guard var list = citizens else { return }
        let tomorrow = day + 1
        // A plea nobody answered: you never showed up.
        if let p = plea, p.day == day, citizen(p.citizenID) != nil {
            let r = ignorePlea()
            report.lines.append(tr("You never went to see them. ") + r.message)
            report.badNews = true
            list = citizens ?? list
        }
        plea = nil

        let downReasons = [tr("Work was terrible today."), tr("I didn't sleep at all last night."), tr("I miss my family a lot lately."),
                           tr("I lost my favorite scarf."), tr("Someone was rude to me at the \(info.building(.market).name)."),
                           tr("I've just felt a little lonely.")]
        for i in list.indices {
            let c = list[i]
            if (c.grudgeUntil ?? 0) >= tomorrow { list[i].mood = .upset; continue }
            let apart = tomorrow - max(c.lastTalk, c.lastHangout ?? 0, c.lastDate, c.joinedDay)
            if c.romance != .none && missingYouOn != false && apart >= 7 {
                list[i].mood = .upset
                list[i].moodReason = tr("You haven't come to see me in \(apart) days.")
                continue
            }
            let r = roll() + happiness / 400 + Double(c.friendship) / 500
            switch r {
            case ..<0.2:
                list[i].mood = .down
                list[i].moodReason = downReasons[Int(roll() * Double(downReasons.count)) % downReasons.count]
            case ..<0.55: list[i].mood = .okay
            case ..<1.0: list[i].mood = .good
            default: list[i].mood = .great
            }
        }
        citizens = list

        // The one you love might need you tomorrow.
        guard let love = people.first(where: { $0.romance != .none }) else { return }
        let apart = tomorrow - max(love.lastTalk, love.lastHangout ?? 0, love.lastDate, love.joinedDay)
        var kind: Plea.Kind?
        if partnerPleasOn != false {
            if missingYouOn != false && apart >= 5 && roll() < 0.35 { kind = .missedYou }
            else if roll() < 0.06 { kind = .badDay }
            else if roll() < 0.05 { kind = .goodNews }
        }
        guard let k = kind else {
            if mood(love) == .great && roll() < 0.3 {
                report.lines.append(tr("\(love.name) stopped by just to give you a hug. They're in a great mood."))
            }
            return
        }
        let text: String
        switch k {
        case .missedYou:
            text = tr("\(love.name) walks right up and hugs you tight. I haven't seen you in \(apart) days. I miss you. Can you stay with me a bit?")
        case .badDay:
            let what = [tr("My day was terrible. Everything went wrong at work."), tr("I got some bad news from home."),
                        tr("I just feel awful today, and I don't know why."), tr("I had a fight with my best friend.")]
            text = tr("\(love.name) finds you, eyes red. \(what[Int(roll() * Double(what.count)) % what.count]) I really need you right now.")
        case .goodNews:
            let what = [tr("I got a promotion!"), tr("I won a prize at the \(info.building(.market).name)!"), tr("My art got picked for a show!"),
                        tr("My family is coming to visit!")]
            text = tr("\(love.name) runs in, bouncing. Guess what! \(what[Int(roll() * Double(what.count)) % what.count]) Will you celebrate with me?")
        }
        plea = Plea(citizenID: love.id, kind: k, day: tomorrow, text: text)
        report.lines.append(text)
    }
}
