import XCTest
@testable import TownCore

final class LocalizationTests: XCTestCase {
    override func tearDown() {
        Loc.missing = nil
        Loc.use(.english)
    }

    func testFillingValues() {
        Loc.use(.portugueseBrazil, table: ["Day %@": "Dia %@", "%@ gave %@ a gift": "%2$@ ganhou um presente de %1$@", "farmer": "fazendeiro",
                                           "%@ percent": "%@ por cento", "50% off": "50% de desconto"])
        let d = 3
        XCTAssertEqual(tr("Day \(d)"), "Dia 3")
        let a = "Ana", b = "Bia"
        XCTAssertEqual(tr("\(a) gave \(b) a gift"), "Bia ganhou um presente de Ana")
        let role = "farmer"
        XCTAssertEqual(tr("Day \(role)"), "Dia fazendeiro", "words from the game's data are translated too")
        XCTAssertEqual(tr("Untranslated \(d)"), "Untranslated 3")
        XCTAssertEqual(tr("\(d) percent"), "3 por cento")
        Loc.use(.english)
        XCTAssertEqual(tr("\(a) gave \(b) a gift"), "Ana gave Bia a gift")
        XCTAssertEqual(tr("100%"), "100%")
    }

    func testSystemLanguage() {
        XCTAssertEqual(Language.fromSystem(["pt-PT"]), .portuguesePortugal)
        XCTAssertEqual(Language.fromSystem(["pt-BR", "en"]), .portugueseBrazil)
        XCTAssertEqual(Language.fromSystem(["fr-FR", "en-US"]), .english)
    }

    /// Every key the game asks for while playing must be one the extractor found, or it could never be translated.
    func testExtractorFindsWhatTheGameAsksFor() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../tools/strings_en.json")
        let keys = try JSONDecoder().decode([String].self, from: Data(contentsOf: url))
        var table: [String: String] = [:]
        for k in keys { table[k] = k }
        Loc.use(.portugueseBrazil, table: table)
        Loc.missing = []
        for theme in ThemeID.allCases {
            var g = GameState(theme: theme, townName: "Test", seed: 7)
            for _ in 0..<160 {
                botTurn(&g)
                _ = g.endDay()
                _ = g.economy()
            }
        }
        _ = GameState.demo()
        let missing = Loc.missing ?? []
        XCTAssertTrue(missing.isEmpty, "Not found by tools/extract_strings.py: \(missing.sorted().prefix(20))")
    }
}

final class GenderTests: XCTestCase {
    override func tearDown() { Loc.use(.english) }

    func testArticlesFollowTheNoun() {
        Loc.use(.portugueseBrazil, table: ["Inside the %@.": "Dentro {do} %@.", "The %@ is empty.": "{O} %@ está {vazio|vazia}."])
        let a = "Biblioteca Pública", b = "Estádio", c = "Usina Elétrica", d = "Grande Salão da Colheita", e = "Estação de Trem"
        XCTAssertEqual(tr("Inside the \(a)."), "Dentro da Biblioteca Pública.")
        XCTAssertEqual(tr("Inside the \(b)."), "Dentro do Estádio.")
        XCTAssertEqual(tr("The \(c) is empty."), "A Usina Elétrica está vazia.")
        XCTAssertEqual(tr("The \(d) is empty."), "O Grande Salão da Colheita está vazio.")
        XCTAssertEqual(tr("The \(e) is empty."), "A Estação de Trem está vazia.")
        XCTAssertTrue(Loc.isFeminine("Casa-Bolha"))
        XCTAssertFalse(Loc.isFeminine("Mapa da cidade"))
    }
}

final class PortugueseGameTests: XCTestCase {
    override func tearDown() { Loc.use(.english) }

    /// Plays every world in Portuguese: no gender words may be left unfilled.
    func testPlayingInPortuguese() throws {
        var langs: [Language] = [.portugueseBrazil, .portuguesePortugal, .turkish]
        if let only = ProcessInfo.processInfo.environment["SHOW_LINES"], let l = Language(rawValue: only) { langs = [l] }
        for lang in langs {
            let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
                .appendingPathComponent("../../TownSimulator/Resources/Lang/\(lang.rawValue).json")
            guard let data = try? Data(contentsOf: url) else { continue }
            Loc.use(lang, table: try JSONDecoder().decode([String: String].self, from: data))
            var lines: [String] = []
            for theme in ThemeID.allCases {
                var g = GameState(theme: theme, townName: "Vila Teste", seed: 11)
                for _ in 0..<120 {
                    botTurn(&g)
                    let r = g.endDay()
                    lines.append(r.summary)
                    lines += r.lines
                }
            }
            let tokens = ["{o}", "{um}", "{do}", "{no}", "{ao}", "{seu}", "{O}", "|", "{DA}", "{A}", "{I}", "{IN}", "{DAN}", "{LA}"]
            let bad = lines.filter { l in tokens.contains { l.contains($0) } }
            XCTAssertTrue(bad.isEmpty, "\(lang): \(bad.prefix(5))")
            if let only = ProcessInfo.processInfo.environment["SHOW_LINES"], only == lang.rawValue {
                var rng = SystemRandomNumberGenerator()
                for l in lines.shuffled(using: &rng).prefix(60) { print("LINE:", l) }
            }
        }
    }
}

final class TurkishTests: XCTestCase {
    override func tearDown() { Loc.use(.english) }

    func testEndingsFollowTheWord() {
        Loc.use(.turkish, table: ["In the %@.": "%@{DA}.", "Go to %@.": "%@{A} git.", "From %@.": "%@{DAN}.",
                                  "You have %@ %@.": "%@ %@ var.", "%@'s shop": "%@{IN} dükkanı", "with %@": "%@{LA}"])
        let lib = "Kütüphane", park = "Park", stad = "Stadyum", n = 3, people = "köylüler", ayse = "Ayşe", sek = "Çiftlik"
        XCTAssertEqual(tr("In the \(lib)."), "Kütüphane'de.")
        XCTAssertEqual(tr("In the \(park)."), "Park'ta.")
        XCTAssertEqual(tr("Go to \(stad)."), "Stadyum'a git.")
        XCTAssertEqual(tr("Go to \(ayse)."), "Ayşe'ye git.")
        XCTAssertEqual(tr("From \(sek)."), "Çiftlik'ten.")
        XCTAssertEqual(tr("\(ayse)'s shop"), "Ayşe'nin dükkanı")
        XCTAssertEqual(tr("with \(park)"), "Park'la")
        XCTAssertEqual(tr("You have \(n) \(people)."), "3 köylü var.")
        let m = 40
        XCTAssertEqual(tr("In the \(m)."), "40'ta.")
        XCTAssertEqual(Language.fromSystem(["tr-TR"]), .turkish)
    }
}
