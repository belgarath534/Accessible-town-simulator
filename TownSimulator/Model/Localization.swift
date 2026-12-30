import Foundation

/// The game's languages. Text is written in English in the code; `tr(...)` looks it up in the chosen
/// language's table (Resources/Lang/<code>.json) and falls back to English when there's no translation.
public enum Language: String, CaseIterable, Codable {
    case english = "en"
    case portugueseBrazil = "pt-BR"
    case portuguesePortugal = "pt-PT"
    case turkish = "tr"

    /// The language's own name, so people can find theirs.
    public var nativeName: String {
        switch self {
        case .english: return "English"
        case .portugueseBrazil: return "Português (Brasil)"
        case .portuguesePortugal: return "Português (Portugal)"
        case .turkish: return "Türkçe"
        }
    }

    /// The best match for the phone's languages.
    public static func fromSystem(_ preferred: [String] = Locale.preferredLanguages) -> Language {
        for code in preferred {
            let c = code.lowercased()
            if c.hasPrefix("pt-pt") || c == "pt-ao" || c.hasPrefix("pt-mz") { return .portuguesePortugal }
            if c.hasPrefix("pt") { return .portugueseBrazil }
            if c.hasPrefix("tr") { return .turkish }
            if c.hasPrefix("en") { return .english }
        }
        return .english
    }
}

public enum Loc {
    /// The language in use.
    public private(set) static var language: Language = .english
    private static var table: [String: String] = [:]
    private static var tables: [Language: [String: String]] = [:]
    /// Where the translation files are; the app sets this to its bundle.
    public static var folder: URL?

    public static func use(_ lang: Language) {
        language = lang
        table = lang == .english ? [:] : load(lang)
    }

    static func load(_ lang: Language) -> [String: String] {
        if let t = tables[lang] { return t }
        guard let url = folder?.appendingPathComponent("\(lang.rawValue).json"),
              let data = try? Data(contentsOf: url),
              let t = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
        tables[lang] = t
        return t
    }

    /// For tests: use a table directly.
    public static func use(_ lang: Language, table t: [String: String]) {
        language = lang
        tables[lang] = t
        table = t
    }

    /// A single word or phrase from the game's data, translated if the table has it.
    public static func word(_ s: String) -> String { table.isEmpty ? s : (table[s] ?? s) }

    /// Looks up a key (English, with %@ for each inserted value) and fills in the values.
    /// Translations can put values in another order with %1$@, %2$@ and so on.
    /// Whether text ends with a number, maybe followed by one word ("3 ", "2 yeni "), so a Turkish noun after it is singular.
    static func afterNumber(_ text: String) -> Bool {
        guard text.hasSuffix(" ") else { return false }
        let words = text.split(separator: " ")
        guard let last = words.last else { return false }
        if last.allSatisfy(\.isNumber) { return true }
        return words.count >= 2 && words[words.count - 2].allSatisfy(\.isNumber) && last.count <= 6
    }

    /// For tests: keys that were looked up but aren't in the table.
    public static var missing: Set<String>?

    public static func text(_ key: String, _ args: [String]) -> String {
        if missing != nil, !table.isEmpty, table[key] == nil { missing?.insert(key) }
        let template = table[key] ?? key
        if args.isEmpty { return template }
        return fill(template, args)
    }

    static func fill(_ template: String, _ args: [String]) -> String {
        // First find which value each placeholder uses, so gender words can look at it.
        var out = ""
        var next = 0
        var i = template.startIndex
        let chars = template
        func placeholder(at j: String.Index) -> (arg: Int, end: String.Index)? {
            guard chars[j] == "%" else { return nil }
            let rest = chars[chars.index(after: j)...]
            if rest.hasPrefix("@") { return (-1, chars.index(j, offsetBy: 2)) }
            if let dollar = rest.firstIndex(of: "$"), let n = Int(rest[rest.startIndex..<dollar]), n >= 1,
               chars.index(after: dollar) < chars.endIndex, chars[chars.index(after: dollar)] == "@" {
                return (n - 1, chars.index(dollar, offsetBy: 2))
            }
            return nil
        }
        /// The value the next placeholder after `j` will use.
        func nextArg(after j: String.Index, counter: Int) -> String? {
            var k = j
            while k < chars.endIndex {
                if let p = placeholder(at: k) {
                    let idx = p.arg >= 0 ? p.arg : counter
                    return idx < args.count ? args[idx] : nil
                }
                k = chars.index(after: k)
            }
            return nil
        }
        var lastArg: String?
        while i < chars.endIndex {
            let c = chars[i]
            if c == "%" {
                if let p = placeholder(at: i) {
                    let idx = p.arg >= 0 ? p.arg : next
                    if p.arg < 0 { next += 1 }
                    var value = idx < args.count ? args[idx] : ""
                    // Turkish uses the singular after a number: "3 köylü", not "3 köylüler".
                    if language == .turkish, value.hasSuffix("lar") || value.hasSuffix("ler"), !value.contains(" "),
                       Loc.afterNumber(out) {
                        value = String(value.dropLast(3))
                    }
                    out += value
                    lastArg = value
                    i = p.end
                    continue
                }
                let after = chars.index(after: i)
                if after < chars.endIndex, chars[after] == "%" {
                    out += "%"
                    i = chars.index(i, offsetBy: 2)
                    continue
                }
            }
            if c == "{", let close = chars[i...].firstIndex(of: "}") {
                let token = String(chars[chars.index(after: i)..<close])
                if let word = genderWord(token, previous: lastArg, next: nextArg(after: close, counter: next)) {
                    out += word
                    i = chars.index(after: close)
                    continue
                }
            }
            out.append(c)
            i = chars.index(after: i)
        }
        return out
    }

    /// Masculine and feminine forms for gender words in translations: {o} {um} {do} {no} {ao} {pelo} {seu}...
    /// look at the next value; {bonito|bonita} looks at the value before it.
    static let articles: [String: String] = ["o": "a", "um": "uma", "do": "da", "no": "na", "ao": "à", "pelo": "pela",
                                             "seu": "sua", "esse": "essa", "este": "esta", "novo": "nova", "dele": "dela"]

    static func genderWord(_ token: String, previous: String?, next: String?) -> String? {
        if turkishSuffixes.contains(token) { return turkishSuffix(token, after: previous ?? "") }
        if token.contains("|") {
            let parts = token.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 2 else { return nil }
            return isFeminine(previous ?? next ?? "") ? parts[1] : parts[0]
        }
        let lower = token.lowercased()
        guard let fem = articles[lower] else { return nil }
        var word = isFeminine(next ?? "") ? fem : lower
        if token.first?.isUppercase == true { word = word.prefix(1).uppercased() + word.dropFirst() }
        return word
    }

    // MARK: Turkish

    /// Turkish endings in translations, attached to the value before them: Kütüphane{DA} -> Kütüphane'de.
    /// DA (in/at), DAN (from), A (to), I (the, object), IN (of), LA (with).
    static let turkishSuffixes: Set<String> = ["DA", "DAN", "A", "I", "IN", "LA"]

    static let turkishNumberWords: [Int: String] = [0: "sıfır", 1: "bir", 2: "iki", 3: "üç", 4: "dört", 5: "beş", 6: "altı",
        7: "yedi", 8: "sekiz", 9: "dokuz", 10: "on", 20: "yirmi", 30: "otuz", 40: "kırk", 50: "elli", 60: "altmış",
        70: "yetmiş", 80: "seksen", 90: "doksan", 100: "yüz", 1000: "bin"]

    /// How a value sounds at its end, for vowel harmony: numbers are read as words.
    static func spokenEnd(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        let digits = trimmed.reversed().prefix { $0.isNumber }
        if !digits.isEmpty, let n = Int(String(digits.reversed())) {
            if n % 10 != 0 { return turkishNumberWords[n % 10]! }
            if n % 100 != 0 { return turkishNumberWords[n % 100]! }
            if n == 0 { return "sıfır" }
            if n % 1000 != 0 { return "yüz" }
            return "bin"
        }
        return String(trimmed.split(separator: " ").last ?? "").lowercased()
    }

    static func turkishSuffix(_ token: String, after value: String) -> String {
        let word = spokenEnd(value)
        let vowels: [Character] = ["a", "e", "ı", "i", "o", "ö", "u", "ü", "â", "î", "û"]
        let lastVowel = word.last(where: { vowels.contains($0) }) ?? "e"
        let back = "aıouâû".contains(lastVowel)
        let round = "oöuüû".contains(lastVowel)
        let endsInVowel = word.last.map { vowels.contains($0) } ?? false
        let hard = word.last.map { "fstkçşhp".contains($0) } ?? false
        let a = back ? "a" : "e"
        let i: String = back ? (round ? "u" : "ı") : (round ? "ü" : "i")
        let isName = value.first.map { $0.isUppercase || $0.isNumber } ?? false
        let mark = isName ? "'" : ""
        var ending: String
        switch token {
        case "DA": ending = (hard ? "t" : "d") + a
        case "DAN": ending = (hard ? "t" : "d") + a + "n"
        case "A": ending = (endsInVowel ? "y" : "") + a
        case "I": ending = (endsInVowel ? "y" : "") + i
        case "IN": ending = (endsInVowel ? "n" : "") + i + "n"
        case "LA": ending = (endsInVowel ? "y" : "") + "l" + a
        default: ending = ""
        }
        return mark + ending
    }

    static let feminineWords: Set<String> = [
        "base", "torre", "rede", "parede", "estante", "capital", "enchente", "tempestade", "nave", "luz", "mansão",
        "ponte", "carne", "fonte", "noite", "árvore", "neve", "chave", "nuvem", "garagem", "estalagem", "carruagem",
        "ópera", "órbita", "colcha", "cúpula", "cápsula", "espaçonave", "fogueira", "lareira", "flor", "mulher", "mãe",
        "avó", "bruxa", "cidade", "vila", "colônia", "estação", "prefeitura", "pedreira", "serraria", "fábrica", "usina",
    ]
    static let masculineInA: Set<String> = ["dia", "mapa", "clima", "planeta", "problema", "sistema", "cinema", "tema",
                                            "programa", "drama", "poema", "pijama", "guarda-roupa", "sofá", "chá", "guia",
                                            "karaokê", "telefonema", "idioma", "panda", "bumerangue"]
    static let skipFirst: Set<String> = ["grande", "velho", "velha", "pequeno", "pequena", "antigo", "antiga", "novo", "nova",
                                         "meu", "minha", "bela", "belo", "primeiro", "primeira", "último", "última"]

    /// Whether a Portuguese noun phrase is feminine, by its main word.
    static func isFeminine(_ phrase: String) -> Bool {
        let words = phrase.lowercased().split(whereSeparator: { $0 == " " || $0 == "," }).map(String.init)
        guard var w = words.first else { return false }
        if skipFirst.contains(w), words.count > 1 { w = words[1] }
        if let dash = w.firstIndex(of: "-"), !masculineInA.contains(w), !feminineWords.contains(w) { w = String(w[..<dash]) }
        if feminineWords.contains(w) { return true }
        if masculineInA.contains(w) { return false }
        for end in ["ção", "são", "dade", "agem", "ice", "ez"] where w.hasSuffix(end) && w != "mez" { return end != "ez" || w.count > 4 }
        return w.hasSuffix("a") || w.hasSuffix("as") && !w.hasSuffix("ás")
    }
}

/// Text to be translated. Write it like a normal string: `tr("Day \(day)")`.
/// The key is the English with %@ where each value goes ("Day %@").
public struct Tr: ExpressibleByStringInterpolation {
    public var key = ""
    public var args: [String] = []

    public init(stringLiteral value: String) { key = value.replacingOccurrences(of: "%", with: "%%") }

    public init(stringInterpolation: Interpolation) {
        key = stringInterpolation.key
        args = stringInterpolation.args
    }

    public struct Interpolation: StringInterpolationProtocol {
        var key = ""
        var args: [String] = []
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ literal: String) { key += literal.replacingOccurrences(of: "%", with: "%%") }
        public mutating func appendInterpolation<T>(_ value: T) {
            key += "%@"
            args.append(String(describing: value))
        }
        /// Inserted words are translated too when they're in the table (a resident's job, a party game),
        /// so data can stay in English.
        public mutating func appendInterpolation(_ value: String) {
            key += "%@"
            args.append(Loc.word(value))
        }
    }
}

/// The translated text.
public func tr(_ t: Tr) -> String {
    var s = Loc.text(t.key, t.args)
    // A key with no values still has its %% doubled; undo that.
    if t.args.isEmpty { s = s.replacingOccurrences(of: "%%", with: "%") }
    // Lowercasing a Turkish capital İ leaves a stray dot (i + U+0307); keep a plain i.
    if Loc.language == .turkish { s = s.replacingOccurrences(of: "i\u{0307}", with: "i") }
    return s
}
