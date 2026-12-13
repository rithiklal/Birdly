import Foundation

/// The classical Panchapakshi rule tables (Bhogar's Panchapakshi Shastram).
public enum PanchapakshiRules {

    // MARK: Main activity of every bird in a yamam

    /// Returns each bird's main activity for the given fortnight, day/night half,
    /// Vedic weekday and yamam (0...4).
    public static func activities(paksha: Paksha, isNight: Bool, weekday: Weekday, yamam: Int) -> [Bird: Activity] {
        precondition((0..<5).contains(yamam))
        let w = weekday.rawValue
        var result: [Bird: Activity] = [:]
        switch (paksha, isNight) {
        case (.shukla, false):
            // Birds in order V, O, Cr, Co, P take Eat, Walk, Rule, Sleep, Die; the eater steps back one bird each yamam.
            let first = [Bird.vulture, .owl, .vulture, .owl, .crow, .cock, .peacock][w]
            let eater = first.offset(-yamam)
            let seq: [Activity] = [.eat, .walk, .rule, .sleep, .die]
            for j in 0..<5 { result[eater.offset(j)] = seq[j] }
        case (.shukla, true):
            // Activities run backwards through the birds; the eater steps forward two birds each yamam.
            let first = [Bird.crow, .cock, .crow, .cock, .peacock, .vulture, .owl][w]
            let eater = first.offset(2 * yamam)
            let seq: [Activity] = [.eat, .walk, .rule, .sleep, .die]
            for j in 0..<5 { result[eater.offset(-j)] = seq[j] }
        case (.krishna, false):
            // Birds taken in reverse order P, Co, Cr, O, V; eater moves back two places each yamam.
            let rev: [Bird] = [.peacock, .cock, .crow, .owl, .vulture]
            let first = [Bird.cock, .peacock, .cock, .crow, .owl, .vulture, .peacock][w]
            let start = rev.firstIndex(of: first)! - 2 * yamam
            let seq: [Activity] = [.eat, .rule, .die, .walk, .sleep]
            for j in 0..<5 { result[rev[((start + j) % 5 + 5) % 5]] = seq[j] }
        case (.krishna, true):
            let first = [Bird.vulture, .cock, .vulture, .owl, .crow, .peacock, .cock][w]
            let eater = first.offset(yamam)
            let seq: [Activity] = [.eat, .rule, .die, .walk, .sleep]
            for j in 0..<5 { result[eater.offset(j)] = seq[j] }
        }
        return result
    }

    // MARK: Sub-periods (sookshma) inside a yamam

    /// Order of sub-activities and their share of a 6-nazhika yamam.
    public static func subPeriodPattern(paksha: Paksha, isNight: Bool) -> [(Activity, Double)] {
        switch (paksha, isNight) {
        case (.shukla, false): [(.eat, 1.5), (.walk, 1.25), (.rule, 2), (.sleep, 0.75), (.die, 0.5)]
        case (.shukla, true): [(.eat, 1.25), (.rule, 1), (.die, 1.5), (.walk, 1.25), (.sleep, 1)]
        case (.krishna, false): [(.eat, 2), (.die, 1.25), (.sleep, 0.5), (.rule, 0.75), (.walk, 1.5)]
        case (.krishna, true): [(.eat, 1.75), (.sleep, 0.75), (.walk, 1.75), (.die, 1), (.rule, 0.75)]
        }
    }

    /// Sub-activity sequence for a bird whose main activity is `main`: it starts with
    /// the main activity and continues in the fortnight's order.
    public static func subSequence(main: Activity, paksha: Paksha, isNight: Bool) -> [(Activity, Double)] {
        let pattern = subPeriodPattern(paksha: paksha, isNight: isNight)
        let start = pattern.firstIndex { $0.0 == main }!
        return (0..<5).map { pattern[(start + $0) % 5] }
    }

    // MARK: Birth bird

    /// Birth bird from the birth nakshatra and the fortnight at birth.
    public static func birthBird(nakshatra: Nakshatra, paksha: Paksha) -> Bird {
        let i = nakshatra.index
        switch paksha {
        case .shukla:
            switch i {
            case 0...4: return .vulture
            case 5...10: return .owl
            case 11...15: return .crow
            case 16...20: return .cock
            default: return .peacock
            }
        case .krishna:
            switch i {
            case 0...4: return .peacock
            case 5...10: return .cock
            case 11...15: return .crow
            case 16...20: return .vulture
            default: return .owl
            }
        }
    }

    /// Birth bird from the vowel sound of the first syllable of the name.
    public static func birthBird(nameSound: NameSound, paksha: Paksha) -> Bird {
        Bird.allCases.first { $0.vowel(in: paksha) == nameSound }!
    }

    // MARK: Day-long weakness (Padu pakshi)

    /// The bird that is powerless for the whole day.
    public static func paduBird(weekday: Weekday, paksha: Paksha) -> Bird {
        switch paksha {
        case .shukla: [Bird.owl, .crow, .cock, .peacock, .vulture, .owl, .vulture][weekday.rawValue]
        case .krishna: [Bird.crow, .owl, .vulture, .peacock, .cock, .peacock, .cock][weekday.rawValue]
        }
    }

    // MARK: Friends and enemies

    public static func friends(of bird: Bird, paksha: Paksha) -> [Bird] {
        switch (paksha, bird) {
        case (.shukla, .vulture): [.peacock, .owl]
        case (.shukla, .owl): [.vulture, .crow]
        case (.shukla, .crow): [.owl, .cock]
        case (.shukla, .cock): [.crow, .peacock]
        case (.shukla, .peacock): [.vulture, .cock]
        case (.krishna, .vulture): [.peacock, .crow]
        case (.krishna, .owl): [.cock, .crow]
        case (.krishna, .crow): [.owl, .vulture]
        case (.krishna, .cock): [.peacock, .owl]
        case (.krishna, .peacock): [.vulture, .cock]
        }
    }

    public static func enemies(of bird: Bird, paksha: Paksha) -> [Bird] {
        switch (paksha, bird) {
        case (.shukla, .vulture): [.crow, .cock]
        case (.shukla, .owl): [.peacock, .cock]
        case (.shukla, .crow): [.vulture, .peacock]
        case (.shukla, .cock): [.vulture, .owl]
        case (.shukla, .peacock): [.owl, .crow]
        case (.krishna, .vulture): [.owl, .cock]
        case (.krishna, .owl): [.vulture, .peacock]
        case (.krishna, .crow): [.peacock, .cock]
        case (.krishna, .cock): [.crow, .vulture]
        case (.krishna, .peacock): [.owl, .crow]
        }
    }
}
