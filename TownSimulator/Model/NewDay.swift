import Foundation

/// Wires the newer systems into the end of each day and into the town's happiness.
extension GameState {
    /// Called from socialDay, before the day number moves on.
    mutating func extrasDay(into report: inout DayReport) {
        challengeDay(into: &report)
        familyDay(into: &report)
        petDay(into: &report)
        rivalDay(into: &report)
        neighborDay(into: &report)
        holidayDay(into: &report)
        weatherDay(into: &report)
        disasterDay(into: &report)
        homeDay(into: &report)
        questDay(into: &report)
        courtDay(into: &report)
        phoneDay(into: &report)
    }

    /// Happiness reasons from families, pets, holidays, rivals and neighbors.
    func extraMoodReasons() -> [(String, Int)] {
        var reasons: [(String, Int)] = []
        if let h = holidayToday { reasons.append((tr("Holiday: \(h.name)"), 4)) }
        if let p = pet, p.love >= 60 { reasons.append((tr("\(p.name) the \(petKind(p)) charms everyone"), law(.petFriendly) ? 3 : 2)) }
        if !kids.isEmpty { reasons.append((tr("Kids playing in the streets"), 2)) }
        if let n = neighbor, n.pact { reasons.append((tr("Sister town \(n.name)"), 2)) }
        if coziness >= 60 { reasons.append((tr("The mayor's \(houseName) is the talk of the town"), 2)) }
        if let r = rivalCitizen { reasons.append((tr("\(r.name) badmouthing you"), -2)) }
        return reasons
    }
}
