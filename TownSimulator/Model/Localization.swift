import Foundation

/// The game's languages. Text is written in English in the code; `tr(...)` looks it up in the chosen
/// language's table (Resources/Lang/<code>.json) and falls back to English when there's no translation.
public enum Language: String, CaseIterable, Codable {
    case english = "en"
    case portugueseBrazil = "pt-BR"
    case portuguesePortugal = "pt-PT"

    /// The language's own name, so people can find theirs.
    public var nativeName: String {
        switch self {
        case .english: return "English"
        case .portugueseBrazil: return "Português (Brasil)"
        case .portuguesePortugal: return "Português (Portugal)"
        }
    }

    /// The best match for the phone's languages.
    public static func fromSystem(_ preferred: [String] = Locale.preferredLanguages) -> Language {
        for code in preferred {
            let c = code.lowercased()
            if c.hasPrefix("pt-pt") || c == "pt-ao" || c.hasPrefix("pt-mz") { return .portuguesePortugal }
            if c.hasPrefix("pt") { return .portugueseBrazil }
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
                    let value = idx < args.count ? args[idx] : ""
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
    let s = Loc.text(t.key, t.args)
    // A key with no values still has its %% doubled; undo that.
    return t.args.isEmpty ? s.replacingOccurrences(of: "%%", with: "%") : s
}
