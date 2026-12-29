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
    public static func text(_ key: String, _ args: [String]) -> String {
        let template = table[key] ?? key
        if args.isEmpty { return template }
        return fill(template, args)
    }

    static func fill(_ template: String, _ args: [String]) -> String {
        var out = ""
        var next = 0
        var i = template.startIndex
        while i < template.endIndex {
            let c = template[i]
            if c == "%" {
                let rest = template[template.index(after: i)...]
                if rest.hasPrefix("@") {
                    out += next < args.count ? args[next] : ""
                    next += 1
                    i = template.index(i, offsetBy: 2)
                    continue
                }
                // %1$@
                if let dollar = rest.firstIndex(of: "$"), let n = Int(rest[rest.startIndex..<dollar]),
                   template.index(after: dollar) < template.endIndex, template[template.index(after: dollar)] == "@" {
                    out += n - 1 < args.count && n >= 1 ? args[n - 1] : ""
                    i = template.index(dollar, offsetBy: 2)
                    continue
                }
                if rest.hasPrefix("%") {
                    out += "%"
                    i = template.index(i, offsetBy: 2)
                    continue
                }
            }
            out.append(c)
            i = template.index(after: i)
        }
        return out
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
