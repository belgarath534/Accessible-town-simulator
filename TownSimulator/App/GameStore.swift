import SwiftUI
import UIKit

/// Holds the town being played, saves it, and speaks and plays sounds for everything that happens.
@MainActor
final class GameStore: ObservableObject {
    @Published var game: GameState?
    @Published var lastMessage: String = ""
    @Published var selectedTab: Tab = .town { didSet { updateOutsideSound() } }
    @Published private(set) var economy = Economy()
    /// Every saved town, newest first. You can have as many as you like, in any world.
    @Published private(set) var saves: [SaveSummary] = []
    /// The save file of the town being played.
    private var currentSlot: String?

    @Published var musicOn: Bool { didSet { audio.musicOn = musicOn; defaults.set(musicOn, forKey: "musicOn") } }
    @Published var musicVolume: Double { didSet { audio.musicVolume = Float(musicVolume); defaults.set(musicVolume, forKey: "musicVolume") } }
    @Published var soundsOn: Bool { didSet { audio.soundsOn = soundsOn; defaults.set(soundsOn, forKey: "soundsOn") } }
    @Published var readNews: Bool { didSet { defaults.set(readNews, forKey: "readNews") } }
    @Published var hapticsOn: Bool { didSet { defaults.set(hapticsOn, forKey: "hapticsOn") } }
    @Published var partnerPleasOn: Bool { didSet { defaults.set(partnerPleasOn, forKey: "partnerPleasOn") } }
    @Published var missingYouOn: Bool { didSet { defaults.set(missingYouOn, forKey: "missingYouOn") } }
    @Published var electionsOn: Bool { didSet { defaults.set(electionsOn, forKey: "electionsOn") } }
    @Published var realSeasons: Bool { didSet { defaults.set(realSeasons, forKey: "realSeasons"); syncSettings() } }
    @Published var ambienceOn: Bool { didSet { audio.ambienceOn = ambienceOn; defaults.set(ambienceOn, forKey: "ambienceOn") } }
    @Published var ambienceVolume: Double { didSet { audio.ambienceVolume = Float(ambienceVolume); defaults.set(ambienceVolume, forKey: "ambienceVolume") } }
    @Published var weatherSoundsOn: Bool { didSet { defaults.set(weatherSoundsOn, forKey: "weatherSoundsOn"); updateOutsideSound() } }
    @Published var disastersOn: Bool { didSet { defaults.set(disastersOn, forKey: "disastersOn"); syncSettings() } }
    @Published var phoneOn: Bool { didSet { defaults.set(phoneOn, forKey: "phoneOn"); syncSettings() } }
    @Published var radioOn: Bool { didSet { defaults.set(radioOn, forKey: "radioOn") } }
    /// "auto" follows the phone's language; otherwise a Language code.
    @Published var languageChoice: String = UserDefaults.standard.string(forKey: "language") ?? "auto" {
        didSet { defaults.set(languageChoice, forKey: "language"); GameStore.applyLanguage() }
    }

    /// Sets the game's language from the saved choice. Called once at launch, before any text is made.
    static func applyLanguage() {
        Loc.folder = Bundle.main.resourceURL
        let choice = UserDefaults.standard.string(forKey: "language") ?? "auto"
        Loc.use(Language(rawValue: choice) ?? Language.fromSystem())
    }

    private let defaults = UserDefaults.standard
    let audio = AudioManager()

    enum Tab: String, Hashable { case town, hall, people, home }
    /// Where you are inside the Town Hall tab.
    @Published var hallPath: [TownHallTab.Room] = []

    // MARK: - Screenshot mode
    // Launch arguments used only to take App Store screenshots:
    //   -screenshots          open a demo town that is never saved
    //   -tab people           start on a tab
    //   -open stadium         open a building of that kind (or "partner" for your partner's page)
    private(set) var demoMode = false
    @Published var demoOpen: String?

    struct SaveSummary: Identifiable {
        var id: String
        var theme: ThemeID
        var modified: Date
        var townName: String
        var day: Int
        var population: Int
        var people: String
        var won: Bool
        var worldName: String
    }

    init() {
        let d = UserDefaults.standard
        d.register(defaults: ["musicOn": true, "musicVolume": 0.35, "soundsOn": true, "readNews": true, "hapticsOn": true,
                               "partnerPleasOn": true, "missingYouOn": true, "electionsOn": true,
                               "realSeasons": true, "ambienceOn": true, "ambienceVolume": 0.6,
                               "weatherSoundsOn": true, "disastersOn": true, "radioOn": true, "phoneOn": true])
        musicOn = d.bool(forKey: "musicOn")
        musicVolume = d.double(forKey: "musicVolume")
        soundsOn = d.bool(forKey: "soundsOn")
        readNews = d.bool(forKey: "readNews")
        hapticsOn = d.bool(forKey: "hapticsOn")
        partnerPleasOn = d.bool(forKey: "partnerPleasOn")
        missingYouOn = d.bool(forKey: "missingYouOn")
        electionsOn = d.bool(forKey: "electionsOn")
        realSeasons = d.bool(forKey: "realSeasons")
        ambienceOn = d.bool(forKey: "ambienceOn")
        ambienceVolume = d.double(forKey: "ambienceVolume")
        weatherSoundsOn = d.bool(forKey: "weatherSoundsOn")
        disastersOn = d.bool(forKey: "disastersOn")
        phoneOn = d.bool(forKey: "phoneOn")
        radioOn = d.bool(forKey: "radioOn")
        audio.ambienceOn = ambienceOn
        audio.ambienceVolume = Float(ambienceVolume)
        audio.musicOn = musicOn
        audio.musicVolume = Float(musicVolume)
        audio.soundsOn = soundsOn
        refreshSaves()
        audio.playMusic("music-menu")
        let args = UserDefaults.standard
        if ProcessInfo.processInfo.arguments.contains("-screenshots") {
            demoMode = true
            audio.musicOn = false
            audio.soundsOn = false
            audio.ambienceOn = false
            if !ProcessInfo.processInfo.arguments.contains("-menu") {
                game = GameState.demo()
                if let g = game { economy = g.economy() }
                let tab = args.string(forKey: "tab") ?? ""
                demoOpen = args.string(forKey: "open")
                if let room = TownHallTab.Room(rawValue: tab) {
                    // The old Build, Buildings and Vehicles tabs live in the Town Hall now.
                    selectedTab = .hall
                    hallPath = [room]
                } else {
                    selectedTab = Tab(rawValue: tab) ?? .town
                }
            }
        }
    }

    /// The building a screenshot should show, by kind name.
    var demoBuildingID: Int? {
        guard let name = demoOpen, let kind = BuildingKind(rawValue: name) else { return nil }
        return game?.buildings.first { $0.kind == kind }?.id
    }

    var demoCitizenID: Int? {
        demoOpen == "partner" ? game?.partner?.id : nil
    }

    var info: ThemeInfo? { game?.info }

    // MARK: - Worlds and saves

    func start(_ theme: ThemeID, townName: String, custom: CustomWorld? = nil) {
        var g = GameState(theme: theme, townName: townName, custom: custom)
        currentSlot = UUID().uuidString
        let welcome = tr("Welcome to \(g.townName)! \(g.info.intro)")
        g.reports = [DayReport(day: 1, summary: tr("Day 1."), lines: [welcome, tr("Tip: two-finger double-tap anywhere ends the day.")])]
        open(g)
        announce(tr("\(g.townName) is founded. Day 1. You have \(g.population) \(g.info.people). Two-finger double-tap anywhere ends the day."))
    }

    func resume(_ slot: String) {
        guard let g = load(slot) else { return }
        currentSlot = slot
        open(g)
        announce(tr("Back in \(g.townName). Day \(g.day). \(g.population) \(g.info.people)."))
    }

    private func open(_ g: GameState) {
        game = g
        selectedTab = .town
        hallPath = []
        lastMessage = ""
        lastPartyLine = nil
        var g = g
        apply(&g)
        game = g
        changed()
        showPlea = g.activePlea != nil
        showDisaster = !showPlea && g.activeDisaster != nil
    }

    func leaveToMenu() {
        save()
        game = nil
        currentSlot = nil
        insideBuilding = false
        audio.stopAmbience()
        refreshSaves()
        audio.playMusic("music-menu")
    }

    /// Deletes a saved town for good. Deleting the town being played goes back to the menu.
    func deleteSave(_ slot: String) {
        try? FileManager.default.removeItem(at: url(for: slot))
        if currentSlot == slot {
            game = nil
            currentSlot = nil
            audio.stopAmbience()
            audio.playMusic("music-menu")
        }
        refreshSaves()
    }

    func deleteCurrentTown() {
        if let slot = currentSlot { deleteSave(slot) }
    }

    private var saveFolder: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// Towns saved before more than one was allowed are called town-farm.json and so on, and still load.
    private func url(for slot: String) -> URL { saveFolder.appendingPathComponent("town-\(slot).json") }

    private func load(_ slot: String) -> GameState? {
        guard let data = try? Data(contentsOf: url(for: slot)) else { return nil }
        return try? JSONDecoder().decode(GameState.self, from: data)
    }

    func save() {
        guard !demoMode, let g = game, let slot = currentSlot, let data = try? JSONEncoder().encode(g) else { return }
        try? data.write(to: url(for: slot), options: .atomic)
    }

    private func refreshSaves() {
        let files = (try? FileManager.default.contentsOfDirectory(at: saveFolder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        var found: [SaveSummary] = []
        for f in files where f.lastPathComponent.hasPrefix("town-") && f.pathExtension == "json" {
            let slot = String(f.deletingPathExtension().lastPathComponent.dropFirst("town-".count))
            guard let g = load(slot) else { continue }
            let modified = (try? f.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            found.append(SaveSummary(id: slot, theme: g.theme, modified: modified, townName: g.townName, day: g.day,
                                     population: g.population, people: g.info.people, won: g.landmarkBuilt, worldName: g.info.name))
        }
        saves = found.sorted { $0.modified > $1.modified }
    }

    /// Settings the game rules need to know about.
    private func apply(_ g: inout GameState) {
        g.partnerPleasOn = partnerPleasOn
        g.missingYouOn = missingYouOn
        g.electionsOn = electionsOn
        let now = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        g.realMonth = realSeasons ? now.month : nil
        g.realDay = realSeasons ? now.day : nil
        g.realYear = realSeasons ? now.year : nil
        g.disastersOn = disastersOn
        g.phoneOn = phoneOn
    }

    private func syncSettings() {
        guard var g = game else { return }
        apply(&g)
        game = g
        changed()
    }

    // Ambience inside buildings, and the weather outside on the Town tab.
    private var insideBuilding = false
    func enter(_ b: Building) {
        insideBuilding = true
        if let g = game { audio.playAmbience(g.ambience(b)) }
    }
    func leaveBuilding() {
        insideBuilding = false
        audio.stopAmbience()
        updateOutsideSound()
    }

    func updateOutsideSound() {
        guard !insideBuilding else { return }
        if let g = game, selectedTab == .town, weatherSoundsOn, let w = g.weather {
            audio.playAmbience(Weathers.sound(w, g.theme), level: 0.5, duck: 0.8)
        } else {
            audio.stopAmbience()
        }
    }

    // Deliveries
    func order(_ index: Int) { act(sound: "sfx-coin") { $0.order(index) } }

    private func changed() {
        if let g = game {
            economy = g.economy()
            // The party has its own song. When it ends, the world's music comes back.
            audio.playMusic(g.party != nil ? "music-party" : g.info.musicFile)
        }
        updateOutsideSound()
        save()
    }

    // Parties
    @Published var lastPartyLine: String?

    // When your partner needs you, everything stops.
    @Published var showPlea = false { didSet { if !showPlea, oldValue, game?.activeDisaster != nil { showDisaster = true } } }
    // So does an emergency.
    @Published var showDisaster = false

    func disasterMove(_ m: DisasterMove) {
        act(sound: "sfx-build") { $0.disasterMove(m) }
        if game?.activeDisaster == nil { showDisaster = false }
    }

    /// Runs any game action: plays its sound, reads the result and saves.
    func run(_ sound: String? = "sfx-good", about citizen: Int? = nil, _ body: (inout GameState) -> ActionResult) {
        act(sound: sound, about: citizen, body)
    }

    func answerPlea(_ r: Response) {
        act(sound: "sfx-good", about: game?.activePlea?.citizenID) { $0.answerPlea(r) }
        showPlea = game?.activePlea != nil
    }

    func ignorePlea() {
        act(sound: "sfx-bad", about: game?.activePlea?.citizenID) { $0.ignorePlea() }
        showPlea = false
    }

    @Published var lastHallLine: String?

    func townHall(_ body: (inout GameState) -> ActionResult) {
        guard var g = game else { return }
        let result = body(&g)
        lastHallLine = result.message
        act(sound: result.ok ? "sfx-good" : nil) { state in
            state = g
            return result
        }
    }

    func apologize(_ id: Int) { act(sound: "sfx-good", about: id) { $0.apologize(id) } }
    func cheerUp(_ id: Int) { act(sound: "sfx-good", about: id) { $0.cheerUp(id) } }

    func startParty(_ guests: [Int]) {
        lastPartyLine = nil
        partyAct { $0.startParty(guests: guests) }
    }

    func partyAct(_ body: (inout GameState) -> ActionResult) {
        guard var g = game else { return }
        let result = body(&g)
        if result.ok { lastPartyLine = result.message }
        act(sound: result.ok ? "sfx-good" : nil) { state in
            state = g
            return result
        }
    }

    // MARK: - Actions

    func build(_ kind: BuildingKind) {
        act(sound: "sfx-build") { $0.build(kind) }
    }

    func buyLand() {
        act(sound: "sfx-coin") { $0.buyLand() }
    }

    func upgrade(_ id: Int) {
        act(sound: "sfx-build") { $0.upgrade(id) }
    }

    func cancel(_ id: Int) {
        act(sound: "sfx-coin") { $0.cancel(id) }
    }

    func demolish(_ id: Int) {
        act(sound: "sfx-coin") { $0.demolish(id) }
    }

    func buy(_ kind: VehicleKind) {
        act(sound: "sfx-vehicle") { $0.buy(kind) }
    }

    func sell(_ id: Int) {
        act(sound: "sfx-coin") { $0.sell(id) }
    }

    // People
    func talk(_ id: Int) { act(sound: nil) { $0.talk(id) } }
    func give(_ id: Int, gift: Int) { act(sound: "sfx-good") { $0.give(id, gift: gift) } }
    func ask(_ id: Int) { act(sound: "sfx-good") { $0.ask(id) } }
    func goOnDate(_ id: Int, at place: BuildingKind?) { act(sound: "sfx-good") { $0.goOnDate(id, at: place) } }
    func converse(_ id: Int, _ topic: Topic) { act(sound: nil, about: id) { $0.converse(id, topic) } }
    func hangOut(_ id: Int, _ activity: Activity, guess: Int = 0) { act(sound: "sfx-good", about: id) { $0.hangOut(id, activity, guess: guess) } }

    func addShift(_ id: Int) { act(sound: "sfx-build") { $0.addShift(id) } }
    func removeShift(_ id: Int) { act(sound: nil) { $0.removeShift(id) } }
    func toggleHireFirst(_ id: Int) { act(sound: nil) { $0.toggleHireFirst(id) } }
    func hire(_ citizen: Int, at building: Int) { act(sound: "sfx-good", about: citizen) { $0.hire(citizen, at: building) } }
    func letGo(_ citizen: Int) { act(sound: nil, about: citizen) { $0.letGo(citizen) } }

    /// The last thing a resident said, so it can be read again on their page.
    @Published var lastWords: [Int: String] = [:]
    func askPartner(_ id: Int) { act(sound: "sfx-levelup") { $0.askPartner(id) } }
    func breakUp(_ id: Int) { act(sound: "sfx-bad") { $0.breakUp(id) } }

    // Special buildings
    func startResearch(_ r: ResearchID) { act(sound: "sfx-build") { $0.startResearch(r) } }
    func trade(_ t: Trade) { act(sound: "sfx-coin") { $0.trade(t) } }
    func markTextsRead() {
        guard var g = game, g.unreadTexts > 0 else { return }
        g.markTextsRead()
        game = g
        changed()
    }
    func setTaxes(_ rate: TaxRate) { act(sound: "sfx-coin") { $0.setTaxes(rate) } }
    func renameWorld(_ world: CustomWorld) { act(sound: "sfx-good") { $0.renameWorld(world) } }
    func holdFestival() { act(sound: "sfx-levelup") { $0.holdFestival() } }

    private func act(sound: String?, about citizen: Int? = nil, _ body: (inout GameState) -> ActionResult) {
        guard var g = game else { return }
        var result = body(&g)
        let new = g.checkAchievements()
        if !new.isEmpty { result.message += " " + GameState.announce(new) }
        game = g
        if let citizen { lastWords[citizen] = result.message }
        if !new.isEmpty { audio.play("sfx-win") }
        changed()
        if result.ok {
            if let sound { audio.play(sound) }
            haptic(.success)
        } else {
            audio.play("sfx-error")
            haptic(.error)
        }
        say(result.message)
    }

    func endDay() {
        guard var g = game else { return }
        apply(&g)
        let report = g.endDay()
        game = g
        changed()
        selectedTab = .town

        if report.won { audio.play("sfx-win") }
        else if report.levelUp { audio.play("sfx-levelup") }
        else if report.finishedSomething { audio.play("sfx-finish") }
        else if report.badNews { audio.play("sfx-bad") }
        else if report.goodNews { audio.play("sfx-good") }
        else { audio.play("sfx-day") }
        haptic(report.badNews ? .warning : .success)

        var spoken = readNews ? ([report.summary] + report.lines).joined(separator: " ") : report.summary
        if radioOn && readNews { spoken = g.radioIntro() + " " + spoken + " " + g.radioOutro() }
        say(spoken, display: report.summary)
        if g.activePlea != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self.showPlea = true }
        } else if g.activeDisaster != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self.showDisaster = true }
        }
    }

    // MARK: - Speech and feel

    func say(_ text: String, display: String? = nil) {
        lastMessage = display ?? text
        announce(text)
    }

    /// Reads text aloud with VoiceOver. Waits a moment so VoiceOver does not talk over it
    /// when reading the button that was just pressed.
    func announce(_ text: String) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        var attributes: [NSAttributedString.Key: Any] = [.accessibilitySpeechQueueAnnouncement: true]
        // Read in the game's language even if the phone is set to another one.
        if Loc.language != .english { attributes[.accessibilitySpeechLanguage] = Loc.language.rawValue }
        let message = NSAttributedString(string: text, attributes: attributes)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            UIAccessibility.post(notification: .announcement, argument: message)
        }
    }

    private func haptic(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard hapticsOn else { return }
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }

    // MARK: - Readouts used by several screens

    func trend(_ n: Int) -> String { n == 0 ? tr("no change") : n > 0 ? tr("up \(n) a day") : tr("down \(-n) a day") }
}
