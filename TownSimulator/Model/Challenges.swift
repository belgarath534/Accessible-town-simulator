import Foundation

// MARK: - A small challenge every day

enum ChallengeKind: String, Codable, CaseIterable {
    case talk, gifts, hangouts, build, trades, mood, petCare, kids
}

struct Challenge: Codable, Equatable {
    var kind: ChallengeKind
    var target: Int
    var day: Int
}

extension GameState {
    func challengeText(_ c: Challenge) -> String {
        switch c.kind {
        case .talk: return tr("Talk to \(c.target) different people today.")
        case .gifts: return tr("Give \(c.target) gifts today.")
        case .hangouts: return tr("Spend time with \(c.target) people today: a walk, a meal or a game.")
        case .build: return tr("Start building or upgrading \(c.target) \(c.target == 1 ? tr("thing") : tr("things")) today.")
        case .trades: return tr("Make \(c.target) \(c.target == 1 ? tr("trade") : tr("trades")) at a \(info.building(.market).name) today.")
        case .mood: return tr("Get the town heading to \(c.target) happiness or more by tonight.")
        case .petCare: return tr("Feed, pet and walk \(pet?.name ?? tr("your pet")) today.")
        case .kids: return tr("Play with every one of your kids today.")
        }
    }

    func challengeProgress(_ c: Challenge) -> Int {
        switch c.kind {
        case .talk: return people.filter { $0.lastTalk == day }.count
        case .gifts: return people.filter { $0.lastGift == day }.count
        case .hangouts: return people.filter { $0.lastHangout == day }.count
        case .build: return startedDay == day ? (startedToday ?? 0) : 0
        case .trades: return tradeDay == day ? (tradesUsed ?? 0) : 0
        case .mood: return economy().happinessTarget
        case .petCare:
            guard let p = pet else { return 0 }
            return [p.lastFed, p.lastPet, p.lastWalk].filter { $0 == day }.count
        case .kids: return kids.filter { $0.lastPlay == day }.count
        }
    }

    func challengeGoal(_ c: Challenge) -> Int {
        switch c.kind {
        case .petCare: return 3
        case .kids: return max(1, kids.count)
        default: return c.target
        }
    }

    func challengeDone(_ c: Challenge) -> Bool { challengeProgress(c) >= challengeGoal(c) }

    /// "2 of 3 done" or "done!"
    func challengeStatus(_ c: Challenge) -> String {
        if challengeDone(c) { return tr("Done! Your reward comes when the day ends.") }
        if c.kind == .mood { return tr("Heading to \(challengeProgress(c)) now.") }
        return tr("\(challengeProgress(c)) of \(challengeGoal(c)) done.")
    }

    var challengeReward: Resources { Resources(coins: 40 + 15 * townLevel) }

    /// Called by build and upgrade, so "start building" challenges can count.
    mutating func noteStarted() {
        if startedDay != day { startedDay = day; startedToday = 0 }
        startedToday = (startedToday ?? 0) + 1
    }

    mutating func challengeDay(into report: inout DayReport) {
        // Today's challenge: checked before the day moves on.
        if let c = challenge, c.day == day {
            if challengeDone(c) {
                var prize = challengeReward
                let streak = (challengeStreak ?? 0) + 1
                challengeStreak = streak
                challengesWon = (challengesWon ?? 0) + 1
                if streak % 5 == 0 { prize = prize + Resources(materials: 30 + 10 * townLevel) }
                stock = stock + prize
                report.lines.append(tr("Daily challenge done! You earned \(info.describe(prize)). Streak: \(streak) \(streak == 1 ? tr("day") : tr("days")) in a row."))
                report.goodNews = true
                if streak >= 7 { grant(.onARoll) }
            } else if (challengeStreak ?? 0) > 0 {
                report.lines.append(tr("You missed today's challenge, so your streak of \(challengeStreak ?? 0) starts over."))
                challengeStreak = 0
            }
        }
        // Tomorrow's challenge.
        var options: [ChallengeKind] = [.talk, .build, .mood]
        if people.count >= 3 { options += [.gifts, .hangouts] }
        if finishedCount(.market) > 0 { options.append(.trades) }
        if pet != nil { options.append(.petCare) }
        if !kids.isEmpty { options.append(.kids) }
        let kind = options[Int(roll() * Double(options.count)) % options.count]
        let target: Int
        switch kind {
        case .talk: target = max(1, min(people.count, 3 + townLevel / 2))
        case .gifts, .hangouts: target = 2
        case .build: target = 1 + townLevel / 3
        case .trades: target = min(2, finishedCount(.market))
        case .mood: target = min(90, Int(happiness.rounded()) + 4)
        case .petCare: target = 3
        case .kids: target = kids.count
        }
        challenge = Challenge(kind: kind, target: target, day: day + 1)
    }
}
