import Foundation

// MARK: - Weather every day

enum Weather: String, Codable, CaseIterable {
    case sunny, cloudy, rain, storm, snow, heat, fog, windy
}

enum Weathers {
    static func name(_ w: Weather, _ theme: ThemeID) -> String {
        switch theme {
        case .space:
            switch w {
            case .sunny: return tr("Clear, starry skies")
            case .cloudy: return tr("Dusty haze")
            case .rain: return tr("Meteor drizzle")
            case .storm: return tr("Solar storm")
            case .snow: return tr("Frost on the domes")
            case .heat: return tr("Solar flare heat")
            case .fog: return tr("Moon dust fog")
            case .windy: return tr("Dust winds")
            }
        case .ocean:
            switch w {
            case .sunny: return tr("Bright, clear water")
            case .cloudy: return tr("Hazy water")
            case .rain: return tr("Rain pattering on the surface far above")
            case .storm: return tr("Storm waves up above")
            case .snow: return tr("A cold current")
            case .heat: return tr("A warm current")
            case .fog: return tr("Murky water")
            case .windy: return tr("Strong currents")
            }
        case .haunted:
            switch w {
            case .sunny: return tr("Clear, bright moonlight")
            case .cloudy: return tr("Clouds across the moon")
            case .rain: return tr("Spooky rain")
            case .storm: return tr("Thunder and lightning")
            case .snow: return tr("Silver snow")
            case .heat: return tr("A warm, sticky night")
            case .fog: return tr("Thick ghostly fog")
            case .windy: return tr("Howling wind")
            }
        case .farm, .city:
            switch w {
            case .sunny: return tr("Sunny")
            case .cloudy: return tr("Cloudy")
            case .rain: return tr("Rainy")
            case .storm: return tr("Thunderstorms")
            case .snow: return tr("Snowing")
            case .heat: return tr("Heat wave")
            case .fog: return tr("Foggy")
            case .windy: return tr("Windy")
            }
        }
    }

    /// What it does to the town, for the forecast.
    static func effect(_ w: Weather, _ info: ThemeInfo) -> String {
        switch w {
        case .sunny: return tr("Everyone's cheerful, and the \(info.building(.stadium).name) and shops are busy.")
        case .cloudy: return tr("Nothing special.")
        case .rain: return tr("Good for \(info.food). People head indoors to museums, libraries, theaters and restaurants.")
        case .storm: return tr("Everyone stays in. A little more \(info.energy) trouble, and a higher chance of disasters.")
        case .snow: return tr("Snow day! People love it, but heating uses more \(info.energy).")
        case .heat: return tr("Hot and grumpy. Cooling uses more \(info.energy), but restaurants and shops sell lots of cold treats.")
        case .fog: return tr("A bit gloomy.")
        case .windy: return tr("Great for \(info.energy): every \(info.building(.energyMaker).name) makes more.")
        }
    }

    /// Picks the weather from the season, with a number from 0 to 1.
    static func roll(_ season: Season, _ r: Double) -> Weather {
        let table: [(Weather, Double)]
        switch season {
        case .winter: table = [(.snow, 0.3), (.cloudy, 0.25), (.sunny, 0.2), (.fog, 0.15), (.storm, 0.1)]
        case .spring: table = [(.rain, 0.35), (.sunny, 0.35), (.cloudy, 0.2), (.windy, 0.1)]
        case .summer: table = [(.sunny, 0.5), (.heat, 0.2), (.storm, 0.15), (.cloudy, 0.15)]
        case .fall: table = [(.rain, 0.3), (.windy, 0.25), (.cloudy, 0.25), (.sunny, 0.15), (.fog, 0.05)]
        }
        var total = 0.0
        for (w, chance) in table {
            total += chance
            if r < total { return w }
        }
        return table.last!.0
    }

    /// The sound outside, on the Town tab.
    static func sound(_ w: Weather, _ theme: ThemeID) -> String {
        switch theme {
        case .ocean: return "amb-weather-underwater"
        case .space: return w == .windy || w == .storm ? "amb-weather-wind" : "amb-weather-dome"
        case .haunted:
            switch w {
            case .rain: return "amb-weather-rain"
            case .storm: return "amb-weather-storm"
            case .windy, .snow: return "amb-weather-wind"
            default: return "amb-weather-night"
            }
        case .farm, .city:
            switch w {
            case .sunny: return "amb-weather-sunny"
            case .cloudy, .fog: return "amb-weather-fog"
            case .rain: return "amb-weather-rain"
            case .storm: return "amb-weather-storm"
            case .snow: return "amb-weather-snow"
            case .heat: return "amb-weather-heat"
            case .windy: return "amb-weather-wind"
            }
        }
    }

    static func mood(_ w: Weather) -> Int {
        switch w {
        case .sunny: return 3
        case .snow: return 2
        case .cloudy, .windy: return 0
        case .rain, .fog: return -1
        case .heat: return -2
        case .storm: return -4
        }
    }

    static func foodFactor(_ w: Weather?) -> Double {
        switch w {
        case .rain: return 1.05
        case .snow, .heat: return 0.95
        default: return 1
        }
    }

    static func energyMadeFactor(_ w: Weather?) -> Double {
        switch w {
        case .windy: return 1.1
        case .storm: return 0.9
        default: return 1
        }
    }

    static func energyUseFactor(_ w: Weather?) -> Double {
        w == .snow || w == .heat ? 1.1 : 1
    }

    /// Indoor places do well in bad weather, outdoor ones in good weather.
    static func coinFactor(_ w: Weather?, _ kind: BuildingKind) -> Double {
        let indoors: Set<BuildingKind> = [.museum, .library, .theater, .restaurant]
        let outdoors: Set<BuildingKind> = [.stadium, .park]
        switch w {
        case .rain, .storm:
            if indoors.contains(kind) { return 1.15 }
            if outdoors.contains(kind) { return 0.85 }
        case .sunny:
            if kind == .stadium || kind == .market { return 1.1 }
        case .heat:
            if kind == .restaurant || kind == .market { return 1.1 }
        default: break
        }
        return 1
    }
}

extension GameState {
    var weatherName: String? { weather.map { Weathers.name($0, theme) } }

    /// "Today: Rainy. Tomorrow: Sunny."
    var forecast: String? {
        guard let w = weather else { return nil }
        var s = tr("Weather today: \(Weathers.name(w, theme)). \(Weathers.effect(w, info))")
        if let t = tomorrowWeather { s += tr(" Tomorrow: \(Weathers.name(t, theme).lowercased()).") }
        return s
    }

    mutating func weatherDay(into report: inout DayReport) {
        let tomorrow = day + 1
        let next = tomorrowWeather ?? Weathers.roll(season(onDay: tomorrow), roll())
        weather = next
        tomorrowWeather = Weathers.roll(season(onDay: tomorrow + 1), roll())
        seenWeather = Array(Set((seenWeather ?? []) + [next])).sorted { $0.rawValue < $1.rawValue }
    }
}
