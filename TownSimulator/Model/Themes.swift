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
        return parts.isEmpty ? "nothing" : parts.joined(separator: ", ")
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
        name: "Farm Village",
        tagline: "Fields, barns and a quiet valley.",
        intro: "You and six neighbors have settled a green valley with two cottages, a wheat field, a lumber mill and a windmill. Grow it into the finest farm town in the land, and one day raise the Great Harvest Hall.",
        defaultTownName: "Willow Creek",
        coins: "coins", food: "food", materials: "wood", energy: "wind power", people: "villagers",
        garageWord: "barn space",
        levelNames: ["Homestead", "Hamlet", "Village", "Market Town", "Breadbasket of the Land", "Harvest City", "Valley Kingdom", "Legend of the Fields"],
        buildings: [
            .house: NamedThing(name: "Cottage", about: "A cozy home for a few villagers."),
            .apartment: NamedThing(name: "Farmhouse Row", about: "A long row of farmhouses for many families."),
            .foodMaker: NamedThing(name: "Wheat Field", about: "Workers grow food here."),
            .materialMaker: NamedThing(name: "Lumber Mill", about: "Workers cut wood for building."),
            .energyMaker: NamedThing(name: "Windmill", about: "Makes wind power for your buildings."),
            .market: NamedThing(name: "Market Stall", about: "Sells your goods for coins every day."),
            .park: NamedThing(name: "Flower Garden", about: "Villagers love to stroll here. Raises happiness."),
            .clinic: NamedThing(name: "Herbalist", about: "Keeps villagers healthy and happy, and protects against sickness."),
            .school: NamedThing(name: "Schoolhouse", about: "Teaches better farming. Every workplace makes more."),
            .garage: NamedThing(name: "Barn", about: "Holds vehicles. Each level fits more."),
            .restaurant: NamedThing(name: "Village Inn", about: "Hot meals and good company. Earns coins and raises happiness."),
            .museum: NamedThing(name: "Farm Museum", about: "Old tractors and stories of the valley. Speeds up research and raises happiness."),
            .stadium: NamedThing(name: "Fairground", about: "Rides, games and the county fair. A big boost to happiness and coins."),
            .airport: NamedThing(name: "Train Station", about: "Trains bring visitors and trade from all over the land. Earns lots of coins."),
            .library: NamedThing(name: "Village Library", about: "Books for everyone. Raises happiness and makes research a day faster."),
            .fireStation: NamedThing(name: "Fire Barn", about: "Volunteers ready with buckets. Fewer bad surprises in town."),
            .hotel: NamedThing(name: "Bed and Breakfast", about: "Cozy rooms for travelers. Earns coins every day."),
            .theater: NamedThing(name: "Barn Theater", about: "Plays and music on hay bales. Earns coins and raises happiness a lot."),
            .townHall: NamedThing(name: "Village Hall", about: "Where the village meets. Write laws and let villagers vote on them."),
            .landmark: NamedThing(name: "Great Harvest Hall", about: "A grand hall for the harvest festival. Building it wins the game."),
        ],
        vehicles: [
            .transport: NamedThing(name: "Hay Wagon", about: "Gives villagers rides to town. Raises happiness."),
            .hauler: NamedThing(name: "Tractor", about: "Helps the fields and the mill. More food and wood."),
            .trader: NamedThing(name: "Trading Cart", about: "Sells goods in nearby towns for coins every day."),
            .emergency: NamedThing(name: "Fire Wagon", about: "Rushes to trouble. Fewer bad surprises in town."),
            .tour: NamedThing(name: "Hay Ride Wagon", about: "Visitors pay for rides around the farms. Earns coins and raises happiness."),
            .builder: NamedThing(name: "Big Tractor", about: "Helps the builders. New buildings and upgrades take a day less."),
        ],
        vehicleNicknames: ["Daisy", "Old Rusty", "Clover", "Buttercup", "Thunder", "Pumpkin", "Maple", "Sunny"],
        residentNames: ["Mira", "Tomas", "Elsie", "Bram", "Nell", "Otto", "Rosa", "Fenn"],
        residentRoles: ["farmer", "baker", "shepherd", "beekeeper", "miller", "weaver"],
        goodEvents: [
            EventTemplate(text: "A traveling merchant bought your extra goods.", effect: .resources(Resources(coins: 60))),
            EventTemplate(text: "Perfect rain fell on the fields.", effect: .resources(Resources(food: 25))),
            EventTemplate(text: "A storm knocked over old trees, free wood for everyone.", effect: .resources(Resources(materials: 30))),
            EventTemplate(text: "The village held a barn dance.", effect: .happiness(10, days: 4)),
            EventTemplate(text: "A family heard about your valley and moved in.", effect: .newcomers(3)),
        ],
        badEvents: [
            EventTemplate(text: "Crows got into the grain store.", effect: .resources(Resources(food: -15))),
            EventTemplate(text: "A fox scared the chickens and everyone is grumpy.", effect: .happiness(-8, days: 3)),
            EventTemplate(text: "A cold snap cracked some fences. Repairs cost wood.", effect: .resources(Resources(materials: -15))),
        ],
        musicFile: "music-farm")

    static let space = ThemeInfo(
        id: .space,
        name: "Space Colony",
        tagline: "A lonely moon, domes and starlight.",
        intro: "Your landing crew of six has set down on a quiet moon with two habitat pods, a hydroponics bay, a small mine and a solar array. Grow the colony among the stars, and one day launch the Space Elevator.",
        defaultTownName: "Nova Base",
        coins: "credits", food: "rations", materials: "alloy", energy: "power", people: "colonists",
        garageWord: "hangar space",
        levelNames: ["Landing Site", "Outpost", "Station", "Colony", "Star City", "Moon Capital", "Planet Hub", "Jewel of the Galaxy"],
        buildings: [
            .house: NamedThing(name: "Habitat Pod", about: "Sealed living space for a few colonists."),
            .apartment: NamedThing(name: "Habitat Tower", about: "A tall tower of pods for many colonists."),
            .foodMaker: NamedThing(name: "Hydroponics Bay", about: "Workers grow rations under lamps."),
            .materialMaker: NamedThing(name: "Asteroid Mine", about: "Workers dig alloy for building."),
            .energyMaker: NamedThing(name: "Solar Array", about: "Makes power for your buildings."),
            .market: NamedThing(name: "Trade Hub", about: "Sells to passing ships for credits every day."),
            .park: NamedThing(name: "Garden Dome", about: "Real trees under glass. Raises happiness."),
            .clinic: NamedThing(name: "Med Bay", about: "Keeps colonists healthy and happy, and protects against sickness."),
            .school: NamedThing(name: "Research Lab", about: "Better methods. Every workplace makes more."),
            .garage: NamedThing(name: "Hangar", about: "Holds vehicles. Each level fits more."),
            .restaurant: NamedThing(name: "Star Diner", about: "Real food under the stars. Earns credits and raises happiness."),
            .museum: NamedThing(name: "Cosmos Museum", about: "Meteorites and old rockets. Speeds up research and raises happiness."),
            .stadium: NamedThing(name: "Zero-G Arena", about: "Sports with no gravity! A big boost to happiness and credits."),
            .airport: NamedThing(name: "Spaceport", about: "Ships from across the galaxy land here. Earns lots of credits."),
            .library: NamedThing(name: "Data Archive", about: "Every book from Earth, and more. Raises happiness and makes research a day faster."),
            .fireStation: NamedThing(name: "Safety Station", about: "Crews ready for any leak or fire. Fewer bad surprises in the colony."),
            .hotel: NamedThing(name: "Orbital Hotel", about: "Rooms with a view of the stars. Earns credits every day."),
            .theater: NamedThing(name: "Holo Theater", about: "Shows made of light. Earns credits and raises happiness a lot."),
            .townHall: NamedThing(name: "Colony Council", about: "The colony council chamber. Write laws and let colonists vote on them."),
            .landmark: NamedThing(name: "Space Elevator", about: "A cable all the way to orbit. Building it wins the game."),
        ],
        vehicles: [
            .transport: NamedThing(name: "Shuttle", about: "Carries colonists around the moon. Raises happiness."),
            .hauler: NamedThing(name: "Cargo Rover", about: "Hauls for the bays and mines. More rations and alloy."),
            .trader: NamedThing(name: "Trade Ship", about: "Flies goods to other colonies for credits every day."),
            .emergency: NamedThing(name: "Rescue Rover", about: "Races to any trouble. Fewer bad surprises in the colony."),
            .tour: NamedThing(name: "Tour Shuttle", about: "Tourists pay to fly past the moons. Earns credits and raises happiness."),
            .builder: NamedThing(name: "Construction Drone", about: "Helps the builders. New buildings and upgrades take a day less."),
        ],
        vehicleNicknames: ["Comet", "Stardust", "Orion", "Little Bear", "Vega", "Nebula", "Rocket", "Halley"],
        residentNames: ["Kira", "Dax", "Juno", "Rhys", "Lumi", "Arlo", "Zara", "Theo"],
        residentRoles: ["pilot", "engineer", "botanist", "medic", "navigator", "geologist"],
        goodEvents: [
            EventTemplate(text: "A cargo drone dropped extra supplies.", effect: .resources(Resources(materials: 35))),
            EventTemplate(text: "A passing ship paid to refuel here.", effect: .resources(Resources(coins: 60))),
            EventTemplate(text: "The plants loved the extra starlight.", effect: .resources(Resources(food: 25))),
            EventTemplate(text: "A meteor shower lit up the sky and everyone watched.", effect: .happiness(10, days: 4)),
            EventTemplate(text: "A transport ship arrived with new colonists.", effect: .newcomers(3)),
        ],
        badEvents: [
            EventTemplate(text: "A dust storm clogged the air filters. Repairs cost alloy.", effect: .resources(Resources(materials: -15))),
            EventTemplate(text: "A cooler failed and some rations spoiled.", effect: .resources(Resources(food: -15))),
            EventTemplate(text: "The radio to Earth went quiet for a while and colonists feel homesick.", effect: .happiness(-8, days: 3)),
        ],
        musicFile: "music-space")

    static let city = ThemeInfo(
        id: .city,
        name: "Big City",
        tagline: "Streets, traffic and bright lights.",
        intro: "Your neighborhood starts with six residents, two small houses, a rooftop farm, a steel factory and a power plant. Grow it into a busy city, and one day build the Sky Tower.",
        defaultTownName: "Riverside",
        coins: "dollars", food: "groceries", materials: "steel", energy: "electricity", people: "residents",
        garageWord: "parking space",
        levelNames: ["Neighborhood", "Small Town", "Town", "City", "Metropolis", "Megacity", "World Capital", "City of Legends"],
        buildings: [
            .house: NamedThing(name: "House", about: "A small home for a few residents."),
            .apartment: NamedThing(name: "Apartment Block", about: "Many homes stacked high."),
            .foodMaker: NamedThing(name: "Urban Farm", about: "Workers grow groceries on rooftops."),
            .materialMaker: NamedThing(name: "Steel Factory", about: "Workers make steel for building."),
            .energyMaker: NamedThing(name: "Power Plant", about: "Makes electricity for your buildings."),
            .market: NamedThing(name: "Shopping Mall", about: "Earns dollars every day."),
            .park: NamedThing(name: "City Park", about: "Grass, benches and a fountain. Raises happiness."),
            .clinic: NamedThing(name: "Hospital", about: "Keeps residents healthy and happy, and protects against sickness."),
            .school: NamedThing(name: "University", about: "Smarter workers. Every workplace makes more."),
            .garage: NamedThing(name: "Parking Garage", about: "Holds vehicles. Each level fits more."),
            .restaurant: NamedThing(name: "Restaurant", about: "Great food downtown. Earns dollars and raises happiness."),
            .museum: NamedThing(name: "Art Museum", about: "Paintings and sculptures. Speeds up research and raises happiness."),
            .stadium: NamedThing(name: "Stadium", about: "Home of the city team. A big boost to happiness and dollars."),
            .airport: NamedThing(name: "Airport", about: "Flights to everywhere. Earns lots of dollars."),
            .library: NamedThing(name: "Public Library", about: "Quiet rooms full of books. Raises happiness and makes research a day faster."),
            .fireStation: NamedThing(name: "Fire Station", about: "Firefighters on call day and night. Fewer bad surprises in the city."),
            .hotel: NamedThing(name: "Grand Hotel", about: "Fancy rooms for visitors. Earns dollars every day."),
            .theater: NamedThing(name: "Theater", about: "Plays, musicals and concerts. Earns dollars and raises happiness a lot."),
            .townHall: NamedThing(name: "City Hall", about: "The heart of local government. Write laws and let residents vote on them."),
            .landmark: NamedThing(name: "Sky Tower", about: "The tallest tower anyone has seen. Building it wins the game."),
        ],
        vehicles: [
            .transport: NamedThing(name: "City Bus", about: "Takes residents around town. Raises happiness."),
            .hauler: NamedThing(name: "Delivery Truck", about: "Delivers for farms and factories. More groceries and steel."),
            .trader: NamedThing(name: "Taxi", about: "Drives customers around for dollars every day."),
            .emergency: NamedThing(name: "Fire Truck", about: "Sirens on, ready to help. Fewer bad surprises in the city."),
            .tour: NamedThing(name: "Tour Bus", about: "Takes visitors around the sights. Earns dollars and raises happiness."),
            .builder: NamedThing(name: "Crane Truck", about: "Helps the builders. New buildings and upgrades take a day less."),
        ],
        vehicleNicknames: ["Speedy", "Big Blue", "Rumble", "Zippy", "Lucky", "Bolt", "Midnight", "Sparky"],
        residentNames: ["Maya", "Leo", "Priya", "Sam", "Nina", "Marco", "Ivy", "Jay"],
        residentRoles: ["chef", "bus driver", "teacher", "musician", "mechanic", "shop owner"],
        goodEvents: [
            EventTemplate(text: "A film crew rented your streets for a movie.", effect: .resources(Resources(coins: 70))),
            EventTemplate(text: "A company donated building steel.", effect: .resources(Resources(materials: 30))),
            EventTemplate(text: "A food festival filled the pantries.", effect: .resources(Resources(food: 25))),
            EventTemplate(text: "Your team won the big game and the whole city is celebrating.", effect: .happiness(10, days: 4)),
            EventTemplate(text: "People read about your city online and moved in.", effect: .newcomers(3)),
        ],
        badEvents: [
            EventTemplate(text: "A water pipe burst downtown. Repairs cost steel.", effect: .resources(Resources(materials: -15))),
            EventTemplate(text: "A traffic jam lasted all day and everyone is cranky.", effect: .happiness(-8, days: 3)),
            EventTemplate(text: "A power flicker spoiled food in the fridges.", effect: .resources(Resources(food: -15))),
        ],
        musicFile: "music-city")

    static let ocean = ThemeInfo(
        id: .ocean,
        name: "Underwater City",
        tagline: "Glass domes on the sea floor.",
        intro: "Six divers have built two bubble homes, a kelp farm, a coral quarry and a current turbine on the quiet sea floor. Grow your city under the waves, and one day raise the Great Pearl Dome.",
        defaultTownName: "Coral Deep",
        coins: "pearls", food: "kelp", materials: "coral stone", energy: "current power", people: "divers",
        garageWord: "dock space",
        levelNames: ["Dive Camp", "Reef Hamlet", "Bubble Town", "Deep City", "Jewel of the Sea", "Ocean Capital", "Kingdom of the Deep", "Legend of the Seas"],
        buildings: [
            .house: NamedThing(name: "Bubble Home", about: "A round glass home for a few divers."),
            .apartment: NamedThing(name: "Coral Tower", about: "A tall tower grown from coral for many divers."),
            .foodMaker: NamedThing(name: "Kelp Farm", about: "Workers grow kelp to eat."),
            .materialMaker: NamedThing(name: "Coral Quarry", about: "Workers cut coral stone for building."),
            .energyMaker: NamedThing(name: "Current Turbine", about: "Ocean currents spin it to make power."),
            .market: NamedThing(name: "Pearl Bazaar", about: "Traders pay pearls every day."),
            .park: NamedThing(name: "Anemone Garden", about: "Colorful and calm. Raises happiness."),
            .clinic: NamedThing(name: "Healing Pool", about: "Keeps divers healthy and happy, and protects against sickness."),
            .school: NamedThing(name: "Ocean Academy", about: "Smarter divers. Every workplace makes more."),
            .garage: NamedThing(name: "Sub Dock", about: "Holds vehicles. Each level fits more."),
            .restaurant: NamedThing(name: "Shell Café", about: "Tasty kelp dishes. Earns pearls and raises happiness."),
            .museum: NamedThing(name: "Shipwreck Museum", about: "Treasures from old ships. Speeds up research and raises happiness."),
            .stadium: NamedThing(name: "Bubble Arena", about: "Dolphin races and water games. A big boost to happiness and pearls."),
            .airport: NamedThing(name: "Surface Port", about: "Ships above trade with your city. Earns lots of pearls."),
            .library: NamedThing(name: "Coral Library", about: "Waterproof books in a coral cave. Raises happiness and makes research a day faster."),
            .fireStation: NamedThing(name: "Rescue Station", about: "Divers ready for leaks and storms. Fewer bad surprises in the city."),
            .hotel: NamedThing(name: "Bubble Hotel", about: "Sleep in a glass bubble among the fish. Earns pearls every day."),
            .theater: NamedThing(name: "Shell Theater", about: "Whale songs and dolphin shows. Earns pearls and raises happiness a lot."),
            .townHall: NamedThing(name: "Council Dome", about: "A great glass dome for meetings. Write laws and let citizens vote on them."),
            .landmark: NamedThing(name: "Great Pearl Dome", about: "A dome that glows like a giant pearl. Building it wins the game."),
        ],
        vehicles: [
            .transport: NamedThing(name: "Bubble Bus", about: "Carries divers between domes. Raises happiness."),
            .hauler: NamedThing(name: "Cargo Sub", about: "Hauls for farms and quarries. More kelp and coral stone."),
            .trader: NamedThing(name: "Trade Sub", about: "Sails to the surface to trade for pearls every day."),
            .emergency: NamedThing(name: "Rescue Sub", about: "Zooms to any trouble. Fewer bad surprises in the city."),
            .tour: NamedThing(name: "Glass-Bottom Boat", about: "Visitors pay to see your city from above. Earns pearls and raises happiness."),
            .builder: NamedThing(name: "Builder Crab", about: "A giant robot crab that helps the builders. New buildings and upgrades take a day less."),
        ],
        vehicleNicknames: ["Bubbles", "Finn", "Squid", "Marlin", "Shelly", "Nautilus", "Pearl", "Wave"],
        residentNames: ["Marina", "Kai", "Coral", "Ronan", "Isla", "Moana", "Dylan", "Pip"],
        residentRoles: ["diver", "kelp farmer", "sub pilot", "marine biologist", "glass maker", "storyteller"],
        goodEvents: [
            EventTemplate(text: "A sunken treasure chest was found.", effect: .resources(Resources(coins: 70))),
            EventTemplate(text: "A warm current brought a huge kelp bloom.", effect: .resources(Resources(food: 25))),
            EventTemplate(text: "Friendly whales sang outside the domes all night.", effect: .happiness(10, days: 4)),
            EventTemplate(text: "Storm waves above tossed coral down to you.", effect: .resources(Resources(materials: 30))),
            EventTemplate(text: "A family of surface people moved to the deep.", effect: .newcomers(3)),
        ],
        badEvents: [
            EventTemplate(text: "A small leak needed patching. Repairs cost coral stone.", effect: .resources(Resources(materials: -15))),
            EventTemplate(text: "A school of hungry fish raided the kelp farm.", effect: .resources(Resources(food: -15))),
            EventTemplate(text: "The water went dark and murky and divers feel gloomy.", effect: .happiness(-8, days: 3)),
        ],
        musicFile: "music-ocean")

    static let haunted = ThemeInfo(
        id: .haunted,
        name: "Haunted Village",
        tagline: "Friendly ghosts, glowing pumpkins and a full moon.",
        intro: "Six brave villagers have moved into an old valley where the ghosts are friendly and the moon is always full. You start with two crooked cottages, a pumpkin patch, a spooky sawmill and a candle works. Grow it into the coziest haunted town there is, and one day raise Moonspire Castle.",
        defaultTownName: "Hollow Hill",
        coins: "coins", food: "pumpkins", materials: "old timber", energy: "candlelight", people: "villagers",
        garageWord: "carriage space",
        levelNames: ["Spooky Camp", "Creaky Hamlet", "Haunted Village", "Moonlit Town", "Ghostly City", "Phantom Capital", "Kingdom of Shadows", "Legend of the Night"],
        buildings: [
            .house: NamedThing(name: "Crooked Cottage", about: "A creaky little home for a few villagers. The ghost in the attic is very polite."),
            .apartment: NamedThing(name: "Old Manor", about: "A big old house with many rooms for many villagers."),
            .foodMaker: NamedThing(name: "Pumpkin Patch", about: "Workers grow giant glowing pumpkins to eat."),
            .materialMaker: NamedThing(name: "Spooky Sawmill", about: "Workers cut old timber for building."),
            .energyMaker: NamedThing(name: "Candle Works", about: "Makes candlelight that keeps the town glowing."),
            .market: NamedThing(name: "Night Market", about: "Stalls open at moonrise. Earns coins every day."),
            .park: NamedThing(name: "Lantern Garden", about: "Paper lanterns and fireflies. Raises happiness."),
            .clinic: NamedThing(name: "Potion Shop", about: "Healing potions keep villagers healthy and happy, and protect against sickness."),
            .school: NamedThing(name: "School of Spells", about: "Smarter villagers. Every workplace makes more."),
            .garage: NamedThing(name: "Carriage House", about: "Holds vehicles. Each level fits more."),
            .restaurant: NamedThing(name: "Cauldron Café", about: "Bubbling soups and pumpkin pie. Earns coins and raises happiness."),
            .museum: NamedThing(name: "Museum of Curiosities", about: "Cursed clocks and talking portraits. Speeds up research and raises happiness."),
            .stadium: NamedThing(name: "Broomstick Arena", about: "Broom races under the full moon. A big boost to happiness and coins."),
            .airport: NamedThing(name: "Bat Tower", about: "Giant friendly bats fly goods to faraway towns. Earns lots of coins."),
            .library: NamedThing(name: "Whispering Library", about: "The books whisper their stories to you. Raises happiness and makes research a day faster."),
            .fireStation: NamedThing(name: "Night Watch", about: "Lantern guards on watch all night. Fewer bad surprises in the village."),
            .hotel: NamedThing(name: "Haunted Inn", about: "Visitors come from far away to meet a real ghost. Earns coins every day."),
            .theater: NamedThing(name: "Phantom Opera House", about: "The ghost choir sings every night. Earns coins and raises happiness a lot."),
            .townHall: NamedThing(name: "Moonlit Hall", about: "Meetings by candlelight. Write laws and let villagers vote on them."),
            .landmark: NamedThing(name: "Moonspire Castle", about: "A castle that touches the moon. Building it wins the game."),
        ],
        vehicles: [
            .transport: NamedThing(name: "Ghost Carriage", about: "Pulled by see-through horses. Raises happiness."),
            .hauler: NamedThing(name: "Pumpkin Cart", about: "Hauls for farms and sawmills. More pumpkins and old timber."),
            .trader: NamedThing(name: "Peddler's Wagon", about: "Sells trinkets in nearby towns for coins every day."),
            .emergency: NamedThing(name: "Lantern Wagon", about: "Rushes to any trouble with bright lanterns. Fewer bad surprises in the village."),
            .tour: NamedThing(name: "Ghost Tour Hayride", about: "Visitors pay for a spooky night ride. Earns coins and raises happiness."),
            .builder: NamedThing(name: "Skeleton Crew", about: "Tireless skeletons help the builders. New buildings and upgrades take a day less."),
        ],
        vehicleNicknames: ["Boo", "Midnight", "Shadow", "Pumpkin", "Bones", "Wisp", "Raven", "Gloom"],
        residentNames: ["Wren", "Edgar", "Luna", "Silas", "Hazel", "Corvin", "Willa", "Grim"],
        residentRoles: ["witch", "lantern keeper", "gravedigger", "potion brewer", "ghost whisperer", "pumpkin farmer"],
        goodEvents: [
            EventTemplate(text: "A friendly ghost showed you where old treasure was buried.", effect: .resources(Resources(coins: 70))),
            EventTemplate(text: "A blue moon made every pumpkin grow twice as big.", effect: .resources(Resources(food: 25))),
            EventTemplate(text: "The ghost choir sang all night and everyone danced.", effect: .happiness(10, days: 4)),
            EventTemplate(text: "An old haunted barn fell down by itself and left good timber behind.", effect: .resources(Resources(materials: 30))),
            EventTemplate(text: "A family who loves spooky things moved to the village.", effect: .newcomers(3)),
        ],
        badEvents: [
            EventTemplate(text: "A mischievous ghost knocked over a timber pile.", effect: .resources(Resources(materials: -15))),
            EventTemplate(text: "Hungry crows raided the pumpkin patch.", effect: .resources(Resources(food: -15))),
            EventTemplate(text: "A thick gray fog rolled in and everyone feels gloomy.", effect: .happiness(-8, days: 3)),
        ],
        musicFile: "music-haunted")
}
