import Foundation

// MARK: - Outfits (unlocked by level)

enum Outfit: String, CaseIterable, Codable {
    case partyHat, bow, shades, scarf, cape, crown, wizardHat, topHat

    var title: String {
        switch self {
        case .partyHat: return "PARTY HAT"
        case .bow: return "BOW"
        case .shades: return "SHADES"
        case .scarf: return "SCARF"
        case .cape: return "CAPE"
        case .crown: return "CROWN"
        case .wizardHat: return "WIZ HAT"
        case .topHat: return "TOP HAT"
        }
    }

    var unlockLevel: Int {
        switch self {
        case .partyHat, .bow: return 2
        case .shades: return 3
        case .scarf, .cape: return 4
        case .crown: return 5
        case .wizardHat: return 6
        case .topHat: return 8
        }
    }
}

// MARK: - Tricks (unlocked by level)

enum Trick: String, CaseIterable {
    case wave, spin, jump, backflip, moonwalk, breakdance

    var title: String { rawValue.uppercased() }

    var unlockLevel: Int {
        switch self {
        case .wave: return 1
        case .spin: return 2
        case .jump: return 3
        case .backflip: return 5
        case .moonwalk: return 7
        case .breakdance: return 10
        }
    }

    var duration: Double {
        switch self {
        case .wave: return 1.6
        case .spin: return 1.2
        case .jump: return 0.9
        case .backflip: return 1.2
        case .moonwalk: return 2.6
        case .breakdance: return 2.6
        }
    }
}

// MARK: - Badges

enum Badge: String, CaseIterable, Codable {
    case firstSnack, glutton, pizzaLover, penSurvivor, nightOwl, dizzy, thrown, trickster,
         fashionista, homeowner, interiorDesigner, richie, level5, evolved, dj, paparazzi, traveler

    var title: String {
        switch self {
        case .firstSnack: return "First Snack"
        case .glutton: return "Ate 100 Files"
        case .pizzaLover: return "Pizza Lover"
        case .penSurvivor: return "Survived the Pen"
        case .nightOwl: return "Night Owl"
        case .dizzy: return "Dizzy!"
        case .thrown: return "Frequent Flyer"
        case .trickster: return "Trickster"
        case .fashionista: return "Fashionista"
        case .homeowner: return "Homeowner"
        case .interiorDesigner: return "Designer"
        case .richie: return "500 Coins"
        case .level5: return "Level 5"
        case .evolved: return "Evolved!"
        case .dj: return "Music Lover"
        case .paparazzi: return "Paparazzi"
        case .traveler: return "Traveler"
        }
    }

    var how: String {
        switch self {
        case .firstSnack: return "eat a file"
        case .glutton: return "eat 100 files"
        case .pizzaLover: return "feed 🍕"
        case .penSurvivor: return "10 min in the pen"
        case .nightOwl: return "be up after 2am"
        case .dizzy: return "shake me"
        case .thrown: return "throw me 10x"
        case .trickster: return "do 10 tricks"
        case .fashionista: return "wear an outfit"
        case .homeowner: return "buy furniture"
        case .interiorDesigner: return "buy everything"
        case .richie: return "have 500 coins"
        case .level5: return "reach level 5"
        case .evolved: return "reach level 10"
        case .dj: return "30 min of music"
        case .paparazzi: return "5 screenshots"
        case .traveler: return "visit a friend"
        }
    }

    var icon: String {
        switch self {
        case .firstSnack: return "🍪"
        case .glutton: return "🍽️"
        case .pizzaLover: return "🍕"
        case .penSurvivor: return "🏠"
        case .nightOwl: return "🦉"
        case .dizzy: return "💫"
        case .thrown: return "✈️"
        case .trickster: return "🎪"
        case .fashionista: return "👒"
        case .homeowner: return "🛋️"
        case .interiorDesigner: return "🖼️"
        case .richie: return "💰"
        case .level5: return "⭐"
        case .evolved: return "🌟"
        case .dj: return "🎧"
        case .paparazzi: return "📸"
        case .traveler: return "🧳"
        }
    }
}

// MARK: - Furniture for Blip's room

enum Furniture: String, CaseIterable, Codable {
    case plant, lamp, rug, poster, beanbag, bookshelf, arcade, tv, aquarium, discoBall

    var title: String {
        switch self {
        case .plant: return "PLANT"
        case .lamp: return "LAMP"
        case .rug: return "RUG"
        case .poster: return "POSTER"
        case .beanbag: return "BEANBAG"
        case .bookshelf: return "BOOKS"
        case .arcade: return "ARCADE"
        case .tv: return "TV"
        case .aquarium: return "FISH TANK"
        case .discoBall: return "DISCO"
        }
    }

    var price: Int {
        switch self {
        case .plant: return 30
        case .lamp: return 40
        case .rug: return 50
        case .poster: return 60
        case .beanbag: return 80
        case .bookshelf: return 100
        case .arcade: return 150
        case .tv: return 180
        case .aquarium: return 220
        case .discoBall: return 300
        }
    }
}

// MARK: - Weather Blip dresses for

enum WeatherKind: String {
    case rain, snow, sunny, cold
}

// MARK: - Settings for things Blip can sense (all off until you turn them on)

struct Senses: Codable, Equatable {
    var mic = false
    var screenshots = false
    var notifications = false
    var weather = false
    var city = ""
    var friends = false

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        mic = try c.decodeIfPresent(Bool.self, forKey: .mic) ?? false
        screenshots = try c.decodeIfPresent(Bool.self, forKey: .screenshots) ?? false
        notifications = try c.decodeIfPresent(Bool.self, forKey: .notifications) ?? false
        weather = try c.decodeIfPresent(Bool.self, forKey: .weather) ?? false
        city = try c.decodeIfPresent(String.self, forKey: .city) ?? ""
        friends = try c.decodeIfPresent(Bool.self, forKey: .friends) ?? false
    }
}

// MARK: - Saved state

struct PetState: Codable {
    var name: String = "Blip"
    var fullness: Double = 70     // 0...100. At 0 it's sad, never dead.
    var happiness: Double = 70    // 0...100
    var xp: Double = 0
    var filesEaten: Int = 0
    var traitPoints: [String: Double] = [:]
    var lastSeen: Date = Date()
    var coins: Int = 0
    var outfit: Outfit?
    var furniture: [Furniture] = []
    var badges: [Badge] = []
    var counters: [String: Double] = [:]
    var senses = Senses()

    init() {}

    // Older saves don't have the newer fields, so every field falls back to its default.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = PetState()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? d.name
        fullness = try c.decodeIfPresent(Double.self, forKey: .fullness) ?? d.fullness
        happiness = try c.decodeIfPresent(Double.self, forKey: .happiness) ?? d.happiness
        xp = try c.decodeIfPresent(Double.self, forKey: .xp) ?? d.xp
        filesEaten = try c.decodeIfPresent(Int.self, forKey: .filesEaten) ?? d.filesEaten
        traitPoints = try c.decodeIfPresent([String: Double].self, forKey: .traitPoints) ?? d.traitPoints
        lastSeen = try c.decodeIfPresent(Date.self, forKey: .lastSeen) ?? d.lastSeen
        coins = try c.decodeIfPresent(Int.self, forKey: .coins) ?? d.coins
        outfit = try? c.decodeIfPresent(Outfit.self, forKey: .outfit)
        furniture = (try? c.decodeIfPresent([Furniture].self, forKey: .furniture)) ?? []
        badges = (try? c.decodeIfPresent([Badge].self, forKey: .badges)) ?? []
        counters = try c.decodeIfPresent([String: Double].self, forKey: .counters) ?? d.counters
        senses = try c.decodeIfPresent(Senses.self, forKey: .senses) ?? d.senses
    }
}

/// What a friend's Blip sends when it comes to visit.
struct VisitorInfo: Codable {
    var name: String
    var trait: String?
    var xp: Double
    var outfit: Outfit?
    var owner: String
}
