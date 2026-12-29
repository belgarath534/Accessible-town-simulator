import Foundation

/// Jobs that matter: a resident working where their skills fit helps three times as much.
enum Jobs {
    /// What a resident at a job that fits them adds, instead of `Inside.starBonus`.
    static let fitBonus = 0.15

    static let fitting: [String: [BuildingKind]] = [
        // Farm
        "farmer": [.foodMaker], "baker": [.restaurant, .market], "shepherd": [.foodMaker, .park],
        "beekeeper": [.foodMaker, .park], "miller": [.foodMaker, .materialMaker], "weaver": [.market, .materialMaker],
        // Space
        "pilot": [.airport, .garage], "engineer": [.energyMaker, .materialMaker], "botanist": [.foodMaker, .park],
        "medic": [.clinic, .fireStation], "navigator": [.airport, .school], "geologist": [.materialMaker, .museum],
        // City
        "chef": [.restaurant, .hotel], "bus driver": [.garage, .airport], "teacher": [.school, .library],
        "musician": [.theater, .stadium], "mechanic": [.materialMaker, .garage, .energyMaker], "shop owner": [.market, .hotel],
        // Ocean
        "diver": [.materialMaker, .fireStation], "kelp farmer": [.foodMaker], "sub pilot": [.garage, .airport],
        "marine biologist": [.school, .clinic, .museum], "glass maker": [.materialMaker, .market], "storyteller": [.theater, .library, .museum],
        // Haunted
        "witch": [.school, .clinic], "lantern keeper": [.energyMaker, .fireStation], "gravedigger": [.materialMaker, .park],
        "potion brewer": [.clinic, .restaurant], "ghost whisperer": [.museum, .theater, .library, .hotel], "pumpkin farmer": [.foodMaker],
    ]

    static func fits(_ role: String) -> [BuildingKind] { fitting[role] ?? [] }
}

extension GameState {
    func fitsJob(_ c: Citizen, _ kind: BuildingKind) -> Bool { Jobs.fits(c.role).contains(kind) }

    /// "Best at: School, Public Library" for the resident's page.
    func bestAt(_ c: Citizen) -> String? {
        let kinds = Jobs.fits(c.role)
        guard !kinds.isEmpty else { return nil }
        return tr("As a \(c.role), \(c.name) is best at: ") + kinds.map { info.building($0).name }.joined(separator: ", ") + "."
    }

    /// How many named residents work where they fit.
    var perfectFits: Int { people.filter { c in workplace(c).map { fitsJob(c, $0.kind) } ?? false }.count }
}
