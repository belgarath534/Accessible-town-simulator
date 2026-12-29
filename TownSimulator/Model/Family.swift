import Foundation

// MARK: - Kids and families

struct Child: Codable, Identifiable, Equatable {
    var id: Int
    var name: String
    var born: Int
    var personality: Personality
    /// How close you are, 0 to 100.
    var bond = 60
    /// Goes up with stories and homework. Smart kids get good jobs when they grow up.
    var learning = 0
    var lastPlay = 0
    var lastStory = 0
    var lastHomework = 0
}

enum LifeStage: String {
    case baby, kid, teen, grownUp

    var word: String {
        switch self {
        case .baby: return tr("baby")
        case .kid: return tr("kid")
        case .teen: return tr("teenager")
        case .grownUp: return tr("grown-up")
        }
    }
}

enum Family {
    static let maxKids = 3
    /// Days from deciding to have a baby until the baby arrives.
    /// A game month: a 60-day game year has 12 of them.
    static let monthDays = 5
    /// Nine game months, like a real baby.
    static let babyMonths = 9
    static let babyDays = monthDays * babyMonths
    static let kidAge = 8
    static let teenAge = 25
    static let grownAge = 40
    static let dinnerFood = 6
    static let names = [tr("Robin"), tr("Sky"), tr("Alex"), tr("Rowan"), tr("Sage"), tr("River"), tr("Jamie"), tr("Quinn"), tr("Remy"), tr("Noa"), tr("Kit"), tr("Ari"), tr("Jules"), tr("Emery"), tr("Wren"), tr("Bailey")]
}

extension GameState {
    var kids: [Child] { children ?? [] }

    /// Your kids who grew up and now live in town.
    var grownKids: [Citizen] { people.filter { $0.yourKid == true } }

    func kid(_ id: Int) -> Child? { kids.first { $0.id == id } }

    func age(_ k: Child) -> Int { max(0, day - k.born) }

    func stage(_ k: Child, onDay d: Int? = nil) -> LifeStage {
        let a = (d ?? day) - k.born
        if a >= Family.grownAge { return .grownUp }
        if a >= Family.teenAge { return .teen }
        if a >= Family.kidAge { return .kid }
        return .baby
    }

    mutating func changeKid(_ id: Int, _ body: (inout Child) -> Void) {
        guard var list = children, let i = list.firstIndex(where: { $0.id == id }) else { return }
        body(&list[i])
        list[i].bond = min(100, max(0, list[i].bond))
        list[i].learning = min(100, max(0, list[i].learning))
        children = list
    }

    func describe(_ k: Child) -> String {
        let s = stage(k)
        var text = tr("\(k.name), your \(s.word), \(age(k)) \(age(k) == 1 ? tr("day") : tr("days")) old. ")
        switch k.bond {
        case 85...: text += tr("Adores you.")
        case 60...: text += tr("Close to you.")
        case 35...: text += tr("Misses you a bit.")
        default: text += tr("Feels left out. Spend time together.")
        }
        if s != .baby { text += tr(" Learning \(k.learning) of 100.") }
        if k.lastPlay == day { text += tr(" Played today.") }
        return text
    }

    // MARK: Having a baby

    func babyCheck() -> String? {
        guard let p = partner else { return tr("You need a partner first.") }
        if babyDue != nil { return tr("Your baby is already on the way! \(babyCountdown() ?? "")") }
        if kids.count + grownKids.count >= Family.maxKids { return tr("Your family is complete, with \(Family.maxKids) kids.") }
        if holdsGrudge(p) || mood(p) == .upset { return tr("\(p.name) is upset with you. Make up first.") }
        if p.friendship < 90 { return tr("Get even closer to \(p.name) first. Friendship \(p.friendship) of 90.") }
        if let youngest = kids.map({ age($0) }).min(), youngest < 10 {
            return tr("Your youngest is only \(days(youngest)) old. Wait until they're 10 days old.")
        }
        return nil
    }

    mutating func talkAboutBaby() -> ActionResult {
        if let problem = babyCheck() { return ActionResult(ok: false, message: problem) }
        guard let p = partner else { return ActionResult(ok: false, message: tr("You need a partner first.")) }
        if mood(p) == .down {
            return ActionResult(ok: false, message: tr("\(p.name): Can we talk about this another day? I'm not feeling great today."))
        }
        babyDue = day + Family.babyDays
        let first = kids.isEmpty && grownKids.isEmpty
        let reply: String
        switch p.personality {
        case .cheerful: reply = first ? tr("Yes! Yes yes yes! We're going to be the best family in \(townName)!") : tr("Another one? I love it! The more the merrier!")
        case .grumpy: reply = first ? tr("A baby? ...Okay. Yes. Don't tell anyone I cried.") : tr("Fine. One more. But I'm picking the name. ...No I'm not. Yes.")
        case .shy: reply = first ? tr("Oh... oh wow. Yes. I'd love that. With you, I'd love that.") : tr("I was secretly hoping you'd ask again.")
        case .dreamy: reply = first ? tr("I've dreamed about this. A little someone with your smile.") : tr("Another little star for our sky. Yes.")
        case .ambitious: reply = first ? tr("Let's do it! I already have a plan. Several plans.") : tr("Expanding the family business? I'm in!")
        }
        return ActionResult(ok: true, message: tr("\(p.name): \(reply) You're expecting! Your baby arrives in \(Family.babyMonths) months, which is \(days(Family.babyDays)) in the game."))
    }

    /// Which month the baby is in, and how long is left, for the People tab and the news.
    func babyCountdown() -> String? {
        guard let due = babyDue else { return nil }
        let left = max(1, due - day)
        let monthsLeft = (left + Family.monthDays - 1) / Family.monthDays
        let month = min(Family.babyMonths, max(1, Family.babyMonths - monthsLeft + 1))
        let rest = monthsLeft <= 1 ? tr("Your baby arrives in \(days(left)).") : tr("About \(monthsLeft) months to go, \(days(left)) in the game.")
        return tr("Month \(month) of \(Family.babyMonths). \(rest)")
    }

    /// News for the start of each new month of waiting.
    func babyMonthNews(monthsDone m: Int) -> String {
        let p = partner?.name ?? tr("Your partner")
        switch m {
        case 1: return tr("Baby news: one month along. \(p) has started craving pickles with \(info.food).")
        case 2: return tr("Baby news: two months along. You heard the heartbeat at the \(info.building(.clinic).name) for the first time. Fast and strong!")
        case 3: return tr("Baby news: three months along. You told the whole town. Everyone keeps asking about names.")
        case 4: return tr("Baby news: four months along. \(p) says the baby is the size of an apple now.")
        case 5: return tr("Baby news: five months along. The baby kicked for the first time! \(p) grabbed your hand so you could feel it.")
        case 6: return tr("Baby news: six months along. You started building a crib. It is a bit wobbly, but it's yours.")
        case 7: return tr("Baby news: seven months along. Neighbors keep dropping off tiny clothes and toys.")
        default: return tr("Baby news: eight months along. The bag is packed by the door. Any day now... well, about a month.")
        }
    }

    mutating func renameKid(_ id: Int, to name: String) -> ActionResult {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 20 else { return ActionResult(ok: false, message: tr("Pick a name up to 20 letters.")) }
        guard let k = kid(id) else { return ActionResult(ok: false, message: tr("That kid isn't here.")) }
        changeKid(id) { $0.name = trimmed }
        return ActionResult(ok: true, message: tr("\(k.name) is now called \(trimmed)."))
    }

    // MARK: Time together

    mutating func playWith(_ id: Int) -> ActionResult {
        let today = day
        guard let k = kid(id) else { return ActionResult(ok: false, message: tr("That kid isn't here.")) }
        if k.lastPlay == day { return ActionResult(ok: false, message: tr("You already played with \(k.name) today.")) }
        let pick = (day + k.id) % 3
        let line: String
        switch stage(k) {
        case .baby:
            line = [tr("You rock \(k.name) gently until they fall asleep on your shoulder."),
                    tr("You make silly faces and \(k.name) giggles so hard they get the hiccups."),
                    tr("\(k.name) grabs your finger and won't let go.")][pick]
        case .kid:
            switch k.personality {
            case .cheerful: line = [tr("You play tag in the \(info.building(.park).name). \(k.name) wins every time. Somehow."), tr("\(k.name) teaches you a dance they made up. It's mostly jumping."), tr("You build the tallest blanket fort in \(townName).")][pick]
            case .grumpy: line = [tr("\(k.name) says games are boring, then plays cards with you for two hours."), tr("You build a model of \(townName). \(k.name) says your part is crooked. It is."), tr("\(k.name) beats you at checkers and pretends not to be proud.")][pick]
            case .shy: line = [tr("\(k.name) shows you a drawing they've been hiding. It's you, as a superhero."), tr("You read comics together without saying a word. It's perfect."), tr("\(k.name) whispers a secret: they want to be mayor one day.")][pick]
            case .dreamy: line = [tr("You lie on the grass and \(k.name) finds a dragon in every cloud."), tr("\(k.name) tells you a story about a town on the moon. You're in it."), tr("You collect shiny stones. \(k.name) names every single one.")][pick]
            case .ambitious: line = [tr("\(k.name) sets up a lemonade stand and makes a profit. You're impressed."), tr("You race to the end of the street. \(k.name) wants a rematch. And another."), tr("\(k.name) asks how taxes work. For fun.")][pick]
            }
        case .teen:
            line = [tr("You shoot hoops behind the \(info.building(.school).name). \(k.name) almost smiles."),
                    tr("\(k.name) plays you their favorite song. It's very loud. You like it anyway."),
                    tr("You teach \(k.name) to drive the \(info.vehicle(.transport).name). Everyone survives.")][pick]
        case .grownUp:
            line = tr("\(k.name) is all grown up.")
        }
        changeKid(id) { $0.bond += 8; $0.lastPlay = today }
        return ActionResult(ok: true, message: line)
    }

    mutating func readStory(_ id: Int) -> ActionResult {
        let today = day
        guard let k = kid(id) else { return ActionResult(ok: false, message: tr("That kid isn't here.")) }
        guard stage(k) == .baby || stage(k) == .kid else { return ActionResult(ok: false, message: tr("\(k.name) says they're way too old for bedtime stories.")) }
        if k.lastStory == day { return ActionResult(ok: false, message: tr("\(k.name) is already asleep. One story a day.")) }
        changeKid(id) { $0.bond += 4; $0.learning += 6; $0.lastStory = today }
        let stories = [tr("the brave little \(info.vehicle(.transport).name)"), tr("the \(info.building(.landmark).name) that touched the sky"),
                       tr("the mayor who made everyone happy"), tr("the lost \(singular(info.people)) who found a home")]
        return ActionResult(ok: true, message: tr("You read \(k.name) the story of \(stories[(day + k.id) % stories.count]). They fall asleep before the end."))
    }

    func homeworkCheck(_ k: Child) -> String? {
        if stage(k) != .kid && stage(k) != .teen { return stage(k) == .baby ? tr("\(k.name) is a baby. No homework yet!") : tr("All grown up.") }
        if finishedCount(.school) == 0 { return tr("Build a \(info.building(.school).name) so \(k.name) can go to school.") }
        if k.lastHomework == day { return tr("Homework's done for today.") }
        return nil
    }

    mutating func helpHomework(_ id: Int) -> ActionResult {
        let today = day
        guard let k = kid(id) else { return ActionResult(ok: false, message: tr("That kid isn't here.")) }
        if let problem = homeworkCheck(k) { return ActionResult(ok: false, message: problem) }
        changeKid(id) { $0.learning += 12; $0.bond += 3; $0.lastHomework = today }
        let subject = [tr("math"), tr("history"), tr("science"), tr("spelling"), tr("art")][(day + k.id) % 5]
        return ActionResult(ok: true, message: tr("You help \(k.name) with \(subject) homework. They get it in the end, and you learn something too."))
    }

    func dinnerCheck() -> String? {
        if partner == nil && kids.isEmpty { return tr("Family dinner needs a family.") }
        if kids.isEmpty { return tr("Family dinner is for when you have kids. Take your partner on a date instead!") }
        if lastFamilyDinner == day { return tr("You already had family dinner tonight.") }
        if stock.food < Family.dinnerFood { return tr("Need \(Family.dinnerFood) \(info.food) for dinner.") }
        return nil
    }

    mutating func familyDinner() -> ActionResult {
        let today = day
        if let problem = dinnerCheck() { return ActionResult(ok: false, message: problem) }
        stock.food -= Family.dinnerFood
        lastFamilyDinner = day
        for k in kids { changeKid(k.id) { $0.bond += 4 } }
        if let p = partner { change(p.id) { $0.friendship += 3; $0.lastHangout = today } }
        let names = kids.map(\.name)
        let chatter = names.count == 1 ? tr("\(names[0]) talks the whole time.") : tr("\(names.dropLast().joined(separator: ", ")) and \(names.last!) argue about who gets the last bite.")
        let partnerLine = partner.map { tr(" \($0.name) catches your eye across the table and smiles.") } ?? ""
        return ActionResult(ok: true, message: tr("Family dinner! \(chatter)\(partnerLine) Everyone feels closer."))
    }

    // MARK: Each day, called by endDay

    mutating func familyDay(into report: inout DayReport) {
        let tomorrow = day + 1
        if let due = babyDue, due > tomorrow {
            let left = due - tomorrow
            if left % Family.monthDays == 0 {
                let done = Family.babyMonths - left / Family.monthDays
                if done >= 1 && done < Family.babyMonths { report.lines.append(babyMonthNews(monthsDone: done)) }
            }
        }
        if let due = babyDue, due <= tomorrow {
            babyDue = nil
            let used = Set(people.map(\.name) + kids.map(\.name))
            let name = Family.names.first { !used.contains($0) } ?? tr("Baby \(kids.count + 1)")
            let personality = partner.flatMap { roll() < 0.5 ? $0.personality : nil } ?? Personality.allCases[Int(roll() * 5) % 5]
            let baby = Child(id: nextID, name: name, born: tomorrow, personality: personality, lastPlay: tomorrow - 1)
            nextID += 1
            children = kids + [baby]
            population += 1
            modifiers.append(Modifier(text: tr("A new baby in town"), happiness: 6, daysLeft: 3))
            let who = partner.map { tr("You and \($0.name) welcomed") } ?? tr("You welcomed")
            report.lines.append(tr("\(who) a baby! Their name is \(name). You can change it on the People tab. The whole town sent flowers."))
            report.goodNews = true
        }
        var grown: [Child] = []
        for k in kids {
            let before = stage(k), after = stage(k, onDay: tomorrow)
            if before != after {
                switch after {
                case .kid:
                    let school = finishedCount(.school) > 0 ? tr(" and started at the \(info.building(.school).name)") : ""
                    report.lines.append(tr("\(k.name) said their first real sentence: \"Mayor, can I have a \(info.vehicle(.transport).name)?\" They're a kid now\(school)!"))
                case .teen:
                    report.lines.append(tr("\(k.name) is a teenager now. They want their own room and say \"ugh\" a lot. They still love you."))
                case .grownUp:
                    grown.append(k)
                case .baby: break
                }
            }
            if tomorrow - k.lastPlay > 5 && k.bond > 20 { changeKid(k.id) { $0.bond -= 2 } }
        }
        for k in grown { growUp(k, into: &report) }
    }

    private mutating func growUp(_ k: Child, into report: inout DayReport) {
        let roles = info.residentRoles
        // A kid who studied hard picks a job the town has a place for.
        let fitting = roles.filter { role in Jobs.fits(role).contains { finishedCount($0) > 0 } }
        let role: String
        if k.learning >= 50, !fitting.isEmpty {
            role = fitting[(k.id + day) % fitting.count]
        } else {
            role = roles[(k.id + day) % roles.count]
        }
        let c = Citizen(id: k.id, name: k.name, role: role, personality: k.personality, favoriteGift: k.id % 3,
                        friendship: max(40, k.bond), joinedDay: day + 1, yourKid: true)
        children = kids.filter { $0.id != k.id }
        citizens = people + [c]
        report.lines.append(tr("\(k.name) is all grown up! They're now a \(role) and live in \(townName). Find them on the People tab. Your heart is very full."))
        report.goodNews = true
        grant(.allGrownUp)
    }
}
