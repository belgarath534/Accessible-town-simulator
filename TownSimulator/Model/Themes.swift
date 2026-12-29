import Foundation

enum ThemeID: String, Codable, CaseIterable, Identifiable {
    case farm, space, city, ocean, haunted
    var id: String { rawValue }
}

enum EventEffect {
    case resources(Resources)
    case happiness(Int, days: Int)
    case newcomers(Int)
}

struct EventTemplate {
    var text: String
    var effect: EventEffect
}

struct NamedThing {
    var name: String
    var about: String
}

/// Everything that makes one world sound different from another.
struct ThemeInfo {
    var id: ThemeID
    var name: String
    var tagline: String
    var intro: String
    var defaultTownName: String
    var coins: String
    var food: String
    var materials: String
    var energy: String
    var people: String
    var garageWord: String
    var levelNames: [String]
    var buildings: [BuildingKind: NamedThing]
    var vehicles: [VehicleKind: NamedThing]
    var vehicleNicknames: [String]
    var residentNames: [String]
    var residentRoles: [String]
    var goodEvents: [EventTemplate]
    var badEvents: [EventTemplate]
    var musicFile: String

    func building(_ kind: BuildingKind) -> NamedThing { buildings[kind]! }
    func vehicle(_ kind: VehicleKind) -> NamedThing { vehicles[kind]! }

    func levelName(_ level: Int) -> String { levelNames[min(max(level, 0), levelNames.count - 1)] }

    /// "120 coins, 30 wood", leaving out anything that is zero.
    func describe(_ r: Resources, signed: Bool = false) -> String {
        var parts: [String] = []
        func amount(_ n: Int) -> String { signed && n > 0 ? "+\(n)" : "\(n)" }
        if r.coins != 0 { parts.append("\(amount(r.coins)) \(coins)") }
        if r.food != 0 { parts.append("\(amount(r.food)) \(food)") }
        if r.materials != 0 { parts.append("\(amount(r.materials)) \(materials)") }
        return parts.isEmpty ? tr("nothing") : parts.joined(separator: ", ")
    }
}

enum Themes {
    static func info(_ id: ThemeID) -> ThemeInfo {
        switch id {
        case .farm: return farm
        case .space: return space
        case .city: return city
        case .ocean: return ocean
        case .haunted: return haunted
        }
    }

    static let farm = ThemeInfo(
        id: .farm,
        name: tr("Farm Village"),
        tagline: tr("Fields, barns and a quiet valley."),
        intro: tr("You and six neighbors have settled a green valley with two cottages, a wheat field, a lumber mill and a windmill. Grow it into the finest farm town in the land, and one day raise the Great Harvest Hall."),
        defaultTownName: tr("Willow Creek"),
        coins: tr("coins"), food: tr("food"), materials: tr("wood"), energy: tr("wind power"), people: tr("villagers"),
        garageWord: tr("barn space"),
        levelNames: [tr("Homestead"), tr("Hamlet"), tr("Village"), tr("Market Town"), tr("Breadbasket of the Land"), tr("Harvest City"), tr("Valley Kingdom"), tr("Legend of the Fields")],
        buildings: [
            .house: NamedThing(name: tr("Cottage"), about: tr("A cozy home for a few villagers.")),
            .apartment: NamedThing(name: tr("Farmhouse Row"), about: tr("A long row of farmhouses for many families.")),
            .foodMaker: NamedThing(name: tr("Wheat Field"), about: tr("Workers grow food here.")),
            .materialMaker: NamedThing(name: tr("Lumber Mill"), about: tr("Workers cut wood for building.")),
            .energyMaker: NamedThing(name: tr("Windmill"), about: tr("Makes wind power for your buildings.")),
            .market: NamedThing(name: tr("Market Stall"), about: tr("Sells your goods for coins every day.")),
            .park: NamedThing(name: tr("Flower Garden"), about: tr("Villagers love to stroll here. Raises happiness.")),
            .clinic: NamedThing(name: tr("Herbalist"), about: tr("Keeps villagers healthy and happy, and protects against sickness.")),
            .school: NamedThing(name: tr("Schoolhouse"), about: tr("Teaches better farming. Every workplace makes more.")),
            .garage: NamedThing(name: tr("Barn"), about: tr("Holds vehicles. Each level fits more.")),
            .restaurant: NamedThing(name: tr("Village Inn"), about: tr("Hot meals and good company. Earns coins and raises happiness.")),
            .museum: NamedThing(name: tr("Farm Museum"), about: tr("Old tractors and stories of the valley. Speeds up research and raises happiness.")),
            .stadium: NamedThing(name: tr("Fairground"), about: tr("Rides, games and the county fair. A big boost to happiness and coins.")),
            .airport: NamedThing(name: tr("Train Station"), about: tr("Trains bring visitors and trade from all over the land. Earns lots of coins.")),
            .library: NamedThing(name: tr("Village Library"), about: tr("Books for everyone. Raises happiness and makes research a day faster.")),
            .fireStation: NamedThing(name: tr("Fire Barn"), about: tr("Volunteers ready with buckets. Fewer bad surprises in town.")),
            .hotel: NamedThing(name: tr("Bed and Breakfast"), about: tr("Cozy rooms for travelers. Earns coins every day.")),
            .theater: NamedThing(name: tr("Barn Theater"), about: tr("Plays and music on hay bales. Earns coins and raises happiness a lot.")),
            .townHall: NamedThing(name: tr("Village Hall"), about: tr("Where the village meets. Write laws and let villagers vote on them.")),
            .landmark: NamedThing(name: tr("Great Harvest Hall"), about: tr("A grand hall for the harvest festival. Building it wins the game.")),
        ],
        vehicles: [
            .transport: NamedThing(name: tr("Hay Wagon"), about: tr("Gives villagers rides to town. Raises happiness.")),
            .hauler: NamedThing(name: tr("Tractor"), about: tr("Helps the fields and the mill. More food and wood.")),
            .trader: NamedThing(name: tr("Trading Cart"), about: tr("Sells goods in nearby towns for coins every day.")),
            .emergency: NamedThing(name: tr("Fire Wagon"), about: tr("Rushes to trouble. Fewer bad surprises in town.")),
            .tour: NamedThing(name: tr("Hay Ride Wagon"), about: tr("Visitors pay for rides around the farms. Earns coins and raises happiness.")),
            .builder: NamedThing(name: tr("Big Tractor"), about: tr("Helps the builders. New buildings and upgrades take a day less.")),
        ],
        vehicleNicknames: [tr("Daisy"), tr("Old Rusty"), tr("Clover"), tr("Buttercup"), tr("Thunder"), tr("Pumpkin"), tr("Maple"), tr("Sunny")],
        residentNames: [tr("Mira"), tr("Tomas"), tr("Elsie"), tr("Bram"), tr("Nell"), tr("Otto"), tr("Rosa"), tr("Fenn")],
        residentRoles: ["farmer", "baker", "shepherd", "beekeeper", "miller", "weaver"],
        goodEvents: [
            EventTemplate(text: tr("A traveling merchant bought your extra goods."), effect: .resources(Resources(coins: 60))),
            EventTemplate(text: tr("Perfect rain fell on the fields."), effect: .resources(Resources(food: 25))),
            EventTemplate(text: tr("A storm knocked over old trees, free wood for everyone."), effect: .resources(Resources(materials: 30))),
            EventTemplate(text: tr("The village held a barn dance."), effect: .happiness(10, days: 4)),
            EventTemplate(text: tr("A family heard about your valley and moved in."), effect: .newcomers(3)),
        ],
        badEvents: [
            EventTemplate(text: tr("Crows got into the grain store."), effect: .resources(Resources(food: -15))),
            EventTemplate(text: tr("A fox scared the chickens and everyone is grumpy."), effect: .happiness(-8, days: 3)),
            EventTemplate(text: tr("A cold snap cracked some fences. Repairs cost wood."), effect: .resources(Resources(materials: -15))),
        ],
        musicFile: "music-farm")

    static let space = ThemeInfo(
        id: .space,
        name: tr("Space Colony"),
        tagline: tr("A lonely moon, domes and starlight."),
        intro: tr("Your landing crew of six has set down on a quiet moon with two habitat pods, a hydroponics bay, a small mine and a solar array. Grow the colony among the stars, and one day launch the Space Elevator."),
        defaultTownName: tr("Nova Base"),
        coins: tr("credits"), food: tr("rations"), materials: tr("alloy"), energy: tr("power"), people: tr("colonists"),
        garageWord: tr("hangar space"),
        levelNames: [tr("Landing Site"), tr("Outpost"), tr("Station"), tr("Colony"), tr("Star City"), tr("Moon Capital"), tr("Planet Hub"), tr("Jewel of the Galaxy")],
        buildings: [
            .house: NamedThing(name: tr("Habitat Pod"), about: tr("Sealed living space for a few colonists.")),
            .apartment: NamedThing(name: tr("Habitat Tower"), about: tr("A tall tower of pods for many colonists.")),
            .foodMaker: NamedThing(name: tr("Hydroponics Bay"), about: tr("Workers grow rations under lamps.")),
            .materialMaker: NamedThing(name: tr("Asteroid Mine"), about: tr("Workers dig alloy for building.")),
            .energyMaker: NamedThing(name: tr("Solar Array"), about: tr("Makes power for your buildings.")),
            .market: NamedThing(name: tr("Trade Hub"), about: tr("Sells to passing ships for credits every day.")),
            .park: NamedThing(name: tr("Garden Dome"), about: tr("Real trees under glass. Raises happiness.")),
            .clinic: NamedThing(name: tr("Med Bay"), about: tr("Keeps colonists healthy and happy, and protects against sickness.")),
            .school: NamedThing(name: tr("Research Lab"), about: tr("Better methods. Every workplace makes more.")),
            .garage: NamedThing(name: tr("Hangar"), about: tr("Holds vehicles. Each level fits more.")),
            .restaurant: NamedThing(name: tr("Star Diner"), about: tr("Real food under the stars. Earns credits and raises happiness.")),
            .museum: NamedThing(name: tr("Cosmos Museum"), about: tr("Meteorites and old rockets. Speeds up research and raises happiness.")),
            .stadium: NamedThing(name: tr("Zero-G Arena"), about: tr("Sports with no gravity! A big boost to happiness and credits.")),
            .airport: NamedThing(name: tr("Spaceport"), about: tr("Ships from across the galaxy land here. Earns lots of credits.")),
            .library: NamedThing(name: tr("Data Archive"), about: tr("Every book from Earth, and more. Raises happiness and makes research a day faster.")),
            .fireStation: NamedThing(name: tr("Safety Station"), about: tr("Crews ready for any leak or fire. Fewer bad surprises in the colony.")),
            .hotel: NamedThing(name: tr("Orbital Hotel"), about: tr("Rooms with a view of the stars. Earns credits every day.")),
            .theater: NamedThing(name: tr("Holo Theater"), about: tr("Shows made of light. Earns credits and raises happiness a lot.")),
            .townHall: NamedThing(name: tr("Colony Council"), about: tr("The colony council chamber. Write laws and let colonists vote on them.")),
            .landmark: NamedThing(name: tr("Space Elevator"), about: tr("A cable all the way to orbit. Building it wins the game.")),
        ],
        vehicles: [
            .transport: NamedThing(name: tr("Shuttle"), about: tr("Carries colonists around the moon. Raises happiness.")),
            .hauler: NamedThing(name: tr("Cargo Rover"), about: tr("Hauls for the bays and mines. More rations and alloy.")),
            .trader: NamedThing(name: tr("Trade Ship"), about: tr("Flies goods to other colonies for credits every day.")),
            .emergency: NamedThing(name: tr("Rescue Rover"), about: tr("Races to any trouble. Fewer bad surprises in the colony.")),
            .tour: NamedThing(name: tr("Tour Shuttle"), about: tr("Tourists pay to fly past the moons. Earns credits and raises happiness.")),
            .builder: NamedThing(name: tr("Construction Drone"), about: tr("Helps the builders. New buildings and upgrades take a day less.")),
        ],
        vehicleNicknames: [tr("Comet"), tr("Stardust"), tr("Orion"), tr("Little Bear"), tr("Vega"), tr("Nebula"), tr("Rocket"), tr("Halley")],
        residentNames: [tr("Kira"), tr("Dax"), tr("Juno"), tr("Rhys"), tr("Lumi"), tr("Arlo"), tr("Zara"), tr("Theo")],
        residentRoles: ["pilot", "engineer", "botanist", "medic", "navigator", "geologist"],
        goodEvents: [
            EventTemplate(text: tr("A cargo drone dropped extra supplies."), effect: .resources(Resources(materials: 35))),
            EventTemplate(text: tr("A passing ship paid to refuel here."), effect: .resources(Resources(coins: 60))),
            EventTemplate(text: tr("The plants loved the extra starlight."), effect: .resources(Resources(food: 25))),
            EventTemplate(text: tr("A meteor shower lit up the sky and everyone watched."), effect: .happiness(10, days: 4)),
            EventTemplate(text: tr("A transport ship arrived with new colonists."), effect: .newcomers(3)),
        ],
        badEvents: [
            EventTemplate(text: tr("A dust storm clogged the air filters. Repairs cost alloy."), effect: .resources(Resources(materials: -15))),
            EventTemplate(text: tr("A cooler failed and some rations spoiled."), effect: .resources(Resources(food: -15))),
            EventTemplate(text: tr("The radio to Earth went quiet for a while and colonists feel homesick."), effect: .happiness(-8, days: 3)),
        ],
        musicFile: "music-space")

    static let city = ThemeInfo(
        id: .city,
        name: tr("Big City"),
        tagline: tr("Streets, traffic and bright lights."),
        intro: tr("Your neighborhood starts with six residents, two small houses, a rooftop farm, a steel factory and a power plant. Grow it into a busy city, and one day build the Sky Tower."),
        defaultTownName: tr("Riverside"),
        coins: tr("dollars"), food: tr("groceries"), materials: tr("steel"), energy: tr("electricity"), people: tr("residents"),
        garageWord: tr("parking space"),
        levelNames: [tr("Neighborhood"), tr("Small Town"), tr("Town"), tr("City"), tr("Metropolis"), tr("Megacity"), tr("World Capital"), tr("City of Legends")],
        buildings: [
            .house: NamedThing(name: tr("House"), about: tr("A small home for a few residents.")),
            .apartment: NamedThing(name: tr("Apartment Block"), about: tr("Many homes stacked high.")),
            .foodMaker: NamedThing(name: tr("Urban Farm"), about: tr("Workers grow groceries on rooftops.")),
            .materialMaker: NamedThing(name: tr("Steel Factory"), about: tr("Workers make steel for building.")),
            .energyMaker: NamedThing(name: tr("Power Plant"), about: tr("Makes electricity for your buildings.")),
            .market: NamedThing(name: tr("Shopping Mall"), about: tr("Earns dollars every day.")),
            .park: NamedThing(name: tr("City Park"), about: tr("Grass, benches and a fountain. Raises happiness.")),
            .clinic: NamedThing(name: tr("Hospital"), about: tr("Keeps residents healthy and happy, and protects against sickness.")),
            .school: NamedThing(name: tr("University"), about: tr("Smarter workers. Every workplace makes more.")),
            .garage: NamedThing(name: tr("Parking Garage"), about: tr("Holds vehicles. Each level fits more.")),
            .restaurant: NamedThing(name: tr("Restaurant"), about: tr("Great food downtown. Earns dollars and raises happiness.")),
            .museum: NamedThing(name: tr("Art Museum"), about: tr("Paintings and sculptures. Speeds up research and raises happiness.")),
            .stadium: NamedThing(name: tr("Stadium"), about: tr("Home of the city team. A big boost to happiness and dollars.")),
            .airport: NamedThing(name: tr("Airport"), about: tr("Flights to everywhere. Earns lots of dollars.")),
            .library: NamedThing(name: tr("Public Library"), about: tr("Quiet rooms full of books. Raises happiness and makes research a day faster.")),
            .fireStation: NamedThing(name: tr("Fire Station"), about: tr("Firefighters on call day and night. Fewer bad surprises in the city.")),
            .hotel: NamedThing(name: tr("Grand Hotel"), about: tr("Fancy rooms for visitors. Earns dollars every day.")),
            .theater: NamedThing(name: tr("Theater"), about: tr("Plays, musicals and concerts. Earns dollars and raises happiness a lot.")),
            .townHall: NamedThing(name: tr("City Hall"), about: tr("The heart of local government. Write laws and let residents vote on them.")),
            .landmark: NamedThing(name: tr("Sky Tower"), about: tr("The tallest tower anyone has seen. Building it wins the game.")),
        ],
        vehicles: [
            .transport: NamedThing(name: tr("City Bus"), about: tr("Takes residents around town. Raises happiness.")),
            .hauler: NamedThing(name: tr("Delivery Truck"), about: tr("Delivers for farms and factories. More groceries and steel.")),
            .trader: NamedThing(name: tr("Taxi"), about: tr("Drives customers around for dollars every day.")),
            .emergency: NamedThing(name: tr("Fire Truck"), about: tr("Sirens on, ready to help. Fewer bad surprises in the city.")),
            .tour: NamedThing(name: tr("Tour Bus"), about: tr("Takes visitors around the sights. Earns dollars and raises happiness.")),
            .builder: NamedThing(name: tr("Crane Truck"), about: tr("Helps the builders. New buildings and upgrades take a day less.")),
        ],
        vehicleNicknames: [tr("Speedy"), tr("Big Blue"), tr("Rumble"), tr("Zippy"), tr("Lucky"), tr("Bolt"), tr("Midnight"), tr("Sparky")],
        residentNames: [tr("Maya"), tr("Leo"), tr("Priya"), tr("Sam"), tr("Nina"), tr("Marco"), tr("Ivy"), tr("Jay")],
        residentRoles: ["chef", "bus driver", "teacher", "musician", "mechanic", "shop owner"],
        goodEvents: [
            EventTemplate(text: tr("A film crew rented your streets for a movie."), effect: .resources(Resources(coins: 70))),
            EventTemplate(text: tr("A company donated building steel."), effect: .resources(Resources(materials: 30))),
            EventTemplate(text: tr("A food festival filled the pantries."), effect: .resources(Resources(food: 25))),
            EventTemplate(text: tr("Your team won the big game and the whole city is celebrating."), effect: .happiness(10, days: 4)),
            EventTemplate(text: tr("People read about your city online and moved in."), effect: .newcomers(3)),
        ],
        badEvents: [
            EventTemplate(text: tr("A water pipe burst downtown. Repairs cost steel."), effect: .resources(Resources(materials: -15))),
            EventTemplate(text: tr("A traffic jam lasted all day and everyone is cranky."), effect: .happiness(-8, days: 3)),
            EventTemplate(text: tr("A power flicker spoiled food in the fridges."), effect: .resources(Resources(food: -15))),
        ],
        musicFile: "music-city")

    static let ocean = ThemeInfo(
        id: .ocean,
        name: tr("Underwater City"),
        tagline: tr("Glass domes on the sea floor."),
        intro: tr("Six divers have built two bubble homes, a kelp farm, a coral quarry and a current turbine on the quiet sea floor. Grow your city under the waves, and one day raise the Great Pearl Dome."),
        defaultTownName: tr("Coral Deep"),
        coins: tr("pearls"), food: tr("kelp"), materials: tr("coral stone"), energy: tr("current power"), people: tr("divers"),
        garageWord: tr("dock space"),
        levelNames: [tr("Dive Camp"), tr("Reef Hamlet"), tr("Bubble Town"), tr("Deep City"), tr("Jewel of the Sea"), tr("Ocean Capital"), tr("Kingdom of the Deep"), tr("Legend of the Seas")],
        buildings: [
            .house: NamedThing(name: tr("Bubble Home"), about: tr("A round glass home for a few divers.")),
            .apartment: NamedThing(name: tr("Coral Tower"), about: tr("A tall tower grown from coral for many divers.")),
            .foodMaker: NamedThing(name: tr("Kelp Farm"), about: tr("Workers grow kelp to eat.")),
            .materialMaker: NamedThing(name: tr("Coral Quarry"), about: tr("Workers cut coral stone for building.")),
            .energyMaker: NamedThing(name: tr("Current Turbine"), about: tr("Ocean currents spin it to make power.")),
            .market: NamedThing(name: tr("Pearl Bazaar"), about: tr("Traders pay pearls every day.")),
            .park: NamedThing(name: tr("Anemone Garden"), about: tr("Colorful and calm. Raises happiness.")),
            .clinic: NamedThing(name: tr("Healing Pool"), about: tr("Keeps divers healthy and happy, and protects against sickness.")),
            .school: NamedThing(name: tr("Ocean Academy"), about: tr("Smarter divers. Every workplace makes more.")),
            .garage: NamedThing(name: tr("Sub Dock"), about: tr("Holds vehicles. Each level fits more.")),
            .restaurant: NamedThing(name: tr("Shell Café"), about: tr("Tasty kelp dishes. Earns pearls and raises happiness.")),
            .museum: NamedThing(name: tr("Shipwreck Museum"), about: tr("Treasures from old ships. Speeds up research and raises happiness.")),
            .stadium: NamedThing(name: tr("Bubble Arena"), about: tr("Dolphin races and water games. A big boost to happiness and pearls.")),
            .airport: NamedThing(name: tr("Surface Port"), about: tr("Ships above trade with your city. Earns lots of pearls.")),
            .library: NamedThing(name: tr("Coral Library"), about: tr("Waterproof books in a coral cave. Raises happiness and makes research a day faster.")),
            .fireStation: NamedThing(name: tr("Rescue Station"), about: tr("Divers ready for leaks and storms. Fewer bad surprises in the city.")),
            .hotel: NamedThing(name: tr("Bubble Hotel"), about: tr("Sleep in a glass bubble among the fish. Earns pearls every day.")),
            .theater: NamedThing(name: tr("Shell Theater"), about: tr("Whale songs and dolphin shows. Earns pearls and raises happiness a lot.")),
            .townHall: NamedThing(name: tr("Council Dome"), about: tr("A great glass dome for meetings. Write laws and let citizens vote on them.")),
            .landmark: NamedThing(name: tr("Great Pearl Dome"), about: tr("A dome that glows like a giant pearl. Building it wins the game.")),
        ],
        vehicles: [
            .transport: NamedThing(name: tr("Bubble Bus"), about: tr("Carries divers between domes. Raises happiness.")),
            .hauler: NamedThing(name: tr("Cargo Sub"), about: tr("Hauls for farms and quarries. More kelp and coral stone.")),
            .trader: NamedThing(name: tr("Trade Sub"), about: tr("Sails to the surface to trade for pearls every day.")),
            .emergency: NamedThing(name: tr("Rescue Sub"), about: tr("Zooms to any trouble. Fewer bad surprises in the city.")),
            .tour: NamedThing(name: tr("Glass-Bottom Boat"), about: tr("Visitors pay to see your city from above. Earns pearls and raises happiness.")),
            .builder: NamedThing(name: tr("Builder Crab"), about: tr("A giant robot crab that helps the builders. New buildings and upgrades take a day less.")),
        ],
        vehicleNicknames: [tr("Bubbles"), tr("Finn"), tr("Squid"), tr("Marlin"), tr("Shelly"), tr("Nautilus"), tr("Pearl"), tr("Wave")],
        residentNames: [tr("Marina"), tr("Kai"), tr("Coral"), tr("Ronan"), tr("Isla"), tr("Moana"), tr("Dylan"), tr("Pip")],
        residentRoles: ["diver", "kelp farmer", "sub pilot", "marine biologist", "glass maker", "storyteller"],
        goodEvents: [
            EventTemplate(text: tr("A sunken treasure chest was found."), effect: .resources(Resources(coins: 70))),
            EventTemplate(text: tr("A warm current brought a huge kelp bloom."), effect: .resources(Resources(food: 25))),
            EventTemplate(text: tr("Friendly whales sang outside the domes all night."), effect: .happiness(10, days: 4)),
            EventTemplate(text: tr("Storm waves above tossed coral down to you."), effect: .resources(Resources(materials: 30))),
            EventTemplate(text: tr("A family of surface people moved to the deep."), effect: .newcomers(3)),
        ],
        badEvents: [
            EventTemplate(text: tr("A small leak needed patching. Repairs cost coral stone."), effect: .resources(Resources(materials: -15))),
            EventTemplate(text: tr("A school of hungry fish raided the kelp farm."), effect: .resources(Resources(food: -15))),
            EventTemplate(text: tr("The water went dark and murky and divers feel gloomy."), effect: .happiness(-8, days: 3)),
        ],
        musicFile: "music-ocean")

    static let haunted = ThemeInfo(
        id: .haunted,
        name: tr("Haunted Village"),
        tagline: tr("Friendly ghosts, glowing pumpkins and a full moon."),
        intro: tr("Six brave villagers have moved into an old valley where the ghosts are friendly and the moon is always full. You start with two crooked cottages, a pumpkin patch, a spooky sawmill and a candle works. Grow it into the coziest haunted town there is, and one day raise Moonspire Castle."),
        defaultTownName: tr("Hollow Hill"),
        coins: tr("coins"), food: tr("pumpkins"), materials: tr("old timber"), energy: tr("candlelight"), people: tr("villagers"),
        garageWord: tr("carriage space"),
        levelNames: [tr("Spooky Camp"), tr("Creaky Hamlet"), tr("Haunted Village"), tr("Moonlit Town"), tr("Ghostly City"), tr("Phantom Capital"), tr("Kingdom of Shadows"), tr("Legend of the Night")],
        buildings: [
            .house: NamedThing(name: tr("Crooked Cottage"), about: tr("A creaky little home for a few villagers. The ghost in the attic is very polite.")),
            .apartment: NamedThing(name: tr("Old Manor"), about: tr("A big old house with many rooms for many villagers.")),
            .foodMaker: NamedThing(name: tr("Pumpkin Patch"), about: tr("Workers grow giant glowing pumpkins to eat.")),
            .materialMaker: NamedThing(name: tr("Spooky Sawmill"), about: tr("Workers cut old timber for building.")),
            .energyMaker: NamedThing(name: tr("Candle Works"), about: tr("Makes candlelight that keeps the town glowing.")),
            .market: NamedThing(name: tr("Night Market"), about: tr("Stalls open at moonrise. Earns coins every day.")),
            .park: NamedThing(name: tr("Lantern Garden"), about: tr("Paper lanterns and fireflies. Raises happiness.")),
            .clinic: NamedThing(name: tr("Potion Shop"), about: tr("Healing potions keep villagers healthy and happy, and protect against sickness.")),
            .school: NamedThing(name: tr("School of Spells"), about: tr("Smarter villagers. Every workplace makes more.")),
            .garage: NamedThing(name: tr("Carriage House"), about: tr("Holds vehicles. Each level fits more.")),
            .restaurant: NamedThing(name: tr("Cauldron Café"), about: tr("Bubbling soups and pumpkin pie. Earns coins and raises happiness.")),
            .museum: NamedThing(name: tr("Museum of Curiosities"), about: tr("Cursed clocks and talking portraits. Speeds up research and raises happiness.")),
            .stadium: NamedThing(name: tr("Broomstick Arena"), about: tr("Broom races under the full moon. A big boost to happiness and coins.")),
            .airport: NamedThing(name: tr("Bat Tower"), about: tr("Giant friendly bats fly goods to faraway towns. Earns lots of coins.")),
            .library: NamedThing(name: tr("Whispering Library"), about: tr("The books whisper their stories to you. Raises happiness and makes research a day faster.")),
            .fireStation: NamedThing(name: tr("Night Watch"), about: tr("Lantern guards on watch all night. Fewer bad surprises in the village.")),
            .hotel: NamedThing(name: tr("Haunted Inn"), about: tr("Visitors come from far away to meet a real ghost. Earns coins every day.")),
            .theater: NamedThing(name: tr("Phantom Opera House"), about: tr("The ghost choir sings every night. Earns coins and raises happiness a lot.")),
            .townHall: NamedThing(name: tr("Moonlit Hall"), about: tr("Meetings by candlelight. Write laws and let villagers vote on them.")),
            .landmark: NamedThing(name: tr("Moonspire Castle"), about: tr("A castle that touches the moon. Building it wins the game.")),
        ],
        vehicles: [
            .transport: NamedThing(name: tr("Ghost Carriage"), about: tr("Pulled by see-through horses. Raises happiness.")),
            .hauler: NamedThing(name: tr("Pumpkin Cart"), about: tr("Hauls for farms and sawmills. More pumpkins and old timber.")),
            .trader: NamedThing(name: tr("Peddler's Wagon"), about: tr("Sells trinkets in nearby towns for coins every day.")),
            .emergency: NamedThing(name: tr("Lantern Wagon"), about: tr("Rushes to any trouble with bright lanterns. Fewer bad surprises in the village.")),
            .tour: NamedThing(name: tr("Ghost Tour Hayride"), about: tr("Visitors pay for a spooky night ride. Earns coins and raises happiness.")),
            .builder: NamedThing(name: tr("Skeleton Crew"), about: tr("Tireless skeletons help the builders. New buildings and upgrades take a day less.")),
        ],
        vehicleNicknames: [tr("Boo"), tr("Midnight"), tr("Shadow"), tr("Pumpkin"), tr("Bones"), tr("Wisp"), tr("Raven"), tr("Gloom")],
        residentNames: [tr("Wren"), tr("Edgar"), tr("Luna"), tr("Silas"), tr("Hazel"), tr("Corvin"), tr("Willa"), tr("Grim")],
        residentRoles: ["witch", "lantern keeper", "gravedigger", "potion brewer", "ghost whisperer", "pumpkin farmer"],
        goodEvents: [
            EventTemplate(text: tr("A friendly ghost showed you where old treasure was buried."), effect: .resources(Resources(coins: 70))),
            EventTemplate(text: tr("A blue moon made every pumpkin grow twice as big."), effect: .resources(Resources(food: 25))),
            EventTemplate(text: tr("The ghost choir sang all night and everyone danced."), effect: .happiness(10, days: 4)),
            EventTemplate(text: tr("An old haunted barn fell down by itself and left good timber behind."), effect: .resources(Resources(materials: 30))),
            EventTemplate(text: tr("A family who loves spooky things moved to the village."), effect: .newcomers(3)),
        ],
        badEvents: [
            EventTemplate(text: tr("A mischievous ghost knocked over a timber pile."), effect: .resources(Resources(materials: -15))),
            EventTemplate(text: tr("Hungry crows raided the pumpkin patch."), effect: .resources(Resources(food: -15))),
            EventTemplate(text: tr("A thick gray fog rolled in and everyone feels gloomy."), effect: .happiness(-8, days: 3)),
        ],
        musicFile: "music-haunted")
}
