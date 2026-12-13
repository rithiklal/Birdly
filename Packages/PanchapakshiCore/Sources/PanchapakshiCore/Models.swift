import Foundation

/// The five birds of Panchapakshi, in their classical order.
public enum Bird: Int, CaseIterable, Codable, Identifiable, Sendable {
    case vulture = 0, owl, crow, cock, peacock

    public var id: Int { rawValue }

    public var name: String {
        switch self {
        case .vulture: "Vulture"
        case .owl: "Owl"
        case .crow: "Crow"
        case .cock: "Cock"
        case .peacock: "Peacock"
        }
    }

    /// Traditional Tamil name.
    public var tamilName: String {
        switch self {
        case .vulture: "Valluru"
        case .owl: "Aanthai"
        case .crow: "Kaakam"
        case .cock: "Kozhi"
        case .peacock: "Mayil"
        }
    }

    /// Asset-catalog image name for the bird's glyph.
    public var glyph: String { "bird-\(String(describing: self))" }

    /// Element (pancha bhuta) for the bright fortnight.
    public var element: String {
        switch self {
        case .vulture: "Fire"
        case .owl: "Air"
        case .crow: "Earth"
        case .cock: "Water"
        case .peacock: "Ether"
        }
    }

    public var direction: String {
        switch self {
        case .vulture: "East"
        case .owl: "South"
        case .crow: "West"
        case .cock: "North"
        case .peacock: "Centre"
        }
    }

    public var colourName: String {
        switch self {
        case .vulture: "Gold"
        case .owl: "White"
        case .crow: "Red"
        case .cock: "Green"
        case .peacock: "Black"
        }
    }

    public var metal: String {
        switch self {
        case .vulture: "Gold"
        case .owl: "Silver"
        case .crow: "Copper"
        case .cock: "Bronze"
        case .peacock: "Iron"
        }
    }

    /// The vowel sound that rules this bird in each fortnight (name method).
    public func vowel(in paksha: Paksha) -> NameSound {
        switch paksha {
        case .shukla: [NameSound.a, .i, .u, .e, .o][rawValue]
        case .krishna: [NameSound.i, .u, .o, .a, .e][rawValue]
        }
    }

    func offset(_ n: Int) -> Bird { Bird(rawValue: ((rawValue + n) % 5 + 5) % 5)! }
}

/// The five activities (tozhil), strongest first by tradition: Rule > Eat > Walk > Sleep > Die.
public enum Activity: String, CaseIterable, Codable, Sendable {
    case rule, eat, walk, sleep, die

    public var name: String {
        switch self {
        case .rule: "Ruling"
        case .eat: "Eating"
        case .walk: "Walking"
        case .sleep: "Sleeping"
        case .die: "Dying"
        }
    }

    public var shortName: String {
        switch self {
        case .rule: "Rule"
        case .eat: "Eat"
        case .walk: "Walk"
        case .sleep: "Sleep"
        case .die: "Die"
        }
    }

    public var tamilName: String {
        switch self {
        case .rule: "Arasu"
        case .eat: "Oon"
        case .walk: "Nadai"
        case .sleep: "Thuyil"
        case .die: "Maranam"
        }
    }

    /// Relative strength used for ratings, 1 (weakest) to 5 (strongest).
    public var strength: Int {
        switch self {
        case .rule: 5
        case .eat: 4
        case .walk: 3
        case .sleep: 2
        case .die: 1
        }
    }

    public var meaning: String {
        switch self {
        case .rule: "Full power. The best time to start important work, negotiate, meet authorities or ask for what you want."
        case .eat: "Strong and nourished. Good for business, buying, travel and most new beginnings."
        case .walk: "Moving but not settled. Fine for routine work, errands and follow-ups; results may be mixed."
        case .sleep: "Low energy. Avoid starting new ventures; rest, plan and wait."
        case .die: "Weakest phase. Avoid important decisions, travel and new starts; keep things simple."
        }
    }
}

public enum Paksha: String, Codable, CaseIterable, Sendable {
    /// Waxing / bright fortnight (Poorva paksha).
    case shukla
    /// Waning / dark fortnight (Apara paksha).
    case krishna

    public var name: String { self == .shukla ? "Shukla Paksha" : "Krishna Paksha" }
    public var subtitle: String { self == .shukla ? "Waxing moon" : "Waning moon" }
}

/// The vowel sound of the first syllable of a name (used by the name method).
public enum NameSound: String, CaseIterable, Codable, Sendable {
    case a, i, u, e, o

    public var label: String {
        switch self {
        case .a: "A / Aa"
        case .i: "I / Ee"
        case .u: "U / Oo"
        case .e: "E / Ae"
        case .o: "O / Oh"
        }
    }

    public var examples: String {
        switch self {
        case .a: "Arun, Kavya, Ramesh"
        case .i: "Indu, Rithik, Kiran"
        case .u: "Uma, Murali, Sundar"
        case .e: "Elango, Revathi, Senthil"
        case .o: "Om, Gopal, Rohan"
        }
    }
}

public struct Nakshatra: Identifiable, Hashable, Sendable {
    public let index: Int
    public var id: Int { index }
    public var name: String { Nakshatra.names[index] }

    public init(index: Int) { self.index = ((index % 27) + 27) % 27 }

    public static let all: [Nakshatra] = (0..<27).map(Nakshatra.init)

    public static let names = [
        "Ashwini", "Bharani", "Krittika", "Rohini", "Mrigashira", "Ardra",
        "Punarvasu", "Pushya", "Ashlesha", "Magha", "Purva Phalguni", "Uttara Phalguni",
        "Hasta", "Chitra", "Swati", "Vishakha", "Anuradha", "Jyeshtha",
        "Mula", "Purva Ashadha", "Uttara Ashadha", "Shravana", "Dhanishta", "Shatabhisha",
        "Purva Bhadrapada", "Uttara Bhadrapada", "Revati"
    ]
}

public enum Weekday: Int, CaseIterable, Codable, Sendable {
    case sunday = 0, monday, tuesday, wednesday, thursday, friday, saturday

    public var name: String {
        ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][rawValue]
    }

    /// From Calendar's 1-based weekday (1 = Sunday).
    public init(calendarWeekday: Int) { self = Weekday(rawValue: (calendarWeekday - 1) % 7)! }
}
