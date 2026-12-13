import Foundation

public struct Place: Codable, Hashable, Sendable {
    public var name: String
    public var latitude: Double
    public var longitude: Double
    public var timeZoneID: String

    public init(name: String, latitude: Double, longitude: Double, timeZoneID: String) {
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.timeZoneID = timeZoneID
    }

    public var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }

    public static let chennai = Place(name: "Chennai", latitude: 13.0827, longitude: 80.2707, timeZoneID: "Asia/Kolkata")
}

public struct SubPeriod: Hashable, Sendable {
    public let activity: Activity
    public let start: Date
    public let end: Date
    public func contains(_ d: Date) -> Bool { d >= start && d < end }
}

/// One of the ten yamams of a Vedic day (five by day, five by night).
public struct Yamam: Identifiable, Hashable, Sendable {
    public let index: Int          // 0...4 within its half
    public let isNight: Bool
    public let start: Date
    public let end: Date
    public let paksha: Paksha
    public let weekday: Weekday
    public let activities: [Bird: Activity]

    public var id: String { "\(isNight ? "N" : "D")\(index)-\(start.timeIntervalSince1970)" }
    public var title: String { "\(isNight ? "Night" : "Day") yamam \(index + 1)" }
    public func contains(_ d: Date) -> Bool { d >= start && d < end }
    public func activity(of bird: Bird) -> Activity { activities[bird]! }

    /// The five sub-periods of this yamam for a given bird.
    public func subPeriods(for bird: Bird) -> [SubPeriod] {
        let seq = PanchapakshiRules.subSequence(main: activity(of: bird), paksha: paksha, isNight: isNight)
        let total = end.timeIntervalSince(start)
        var t = start
        return seq.enumerated().map { i, item in
            let e = i == 4 ? end : t.addingTimeInterval(total * item.1 / 6)
            defer { t = e }
            return SubPeriod(activity: item.0, start: t, end: e)
        }
    }

    public func rulingBird() -> Bird { activities.first { $0.value == .rule }!.key }
}

/// A full Vedic day: sunrise to the next sunrise.
public struct DaySchedule: Sendable {
    public let place: Place
    public let sunrise: Date
    public let sunset: Date
    public let nextSunrise: Date
    public let weekday: Weekday
    public let yamams: [Yamam]

    public var dayYamams: [Yamam] { yamams.filter { !$0.isNight } }
    public var nightYamams: [Yamam] { yamams.filter { $0.isNight } }
    public var paksha: Paksha { yamams[0].paksha }
    public var tithi: Int { Astronomy.tithi(sunrise) }
    public var nakshatra: Nakshatra { Astronomy.nakshatra(sunrise) }

    public func yamam(at d: Date) -> Yamam? { yamams.first { $0.contains(d) } }
    public func contains(_ d: Date) -> Bool { d >= sunrise && d < nextSunrise }

    public func paduBird() -> Bird { PanchapakshiRules.paduBird(weekday: weekday, paksha: paksha) }
}

public enum TithiName {
    static let names = ["Pratipada", "Dwitiya", "Tritiya", "Chaturthi", "Panchami", "Shashthi", "Saptami",
                        "Ashtami", "Navami", "Dashami", "Ekadashi", "Dwadashi", "Trayodashi", "Chaturdashi"]
    public static func name(_ tithi: Int) -> String {
        if tithi == 14 { return "Purnima" }
        if tithi == 29 { return "Amavasya" }
        return names[tithi % 15]
    }
}

public enum PanchapakshiEngine {

    /// Schedule for the Vedic day that begins at sunrise on the civil date of `date` in the place's time zone.
    public static func schedule(forCivilDate date: Date, place: Place) -> DaySchedule {
        let tz = place.timeZone
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let today = Astronomy.sunEvents(on: date, latitude: place.latitude, longitude: place.longitude, timeZone: tz)
        let tomorrowDate = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: date))!
        let tomorrow = Astronomy.sunEvents(on: tomorrowDate, latitude: place.latitude, longitude: place.longitude, timeZone: tz)
        let noon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: date)!
        // Fallback to 06:00 / 18:00 where the Sun does not rise or set.
        let sunrise = today.rise ?? noon.addingTimeInterval(-6 * 3600)
        let sunset = today.set ?? noon.addingTimeInterval(6 * 3600)
        let nextSunrise = tomorrow.rise ?? sunrise.addingTimeInterval(86400)
        let weekday = Weekday(calendarWeekday: cal.component(.weekday, from: sunrise))

        var yamams: [Yamam] = []
        for (isNight, from, to) in [(false, sunrise, sunset), (true, sunset, nextSunrise)] {
            let len = to.timeIntervalSince(from) / 5
            for i in 0..<5 {
                let s = from.addingTimeInterval(len * Double(i))
                let e = i == 4 ? to : s.addingTimeInterval(len)
                let paksha = Astronomy.paksha(s)
                let acts = PanchapakshiRules.activities(paksha: paksha, isNight: isNight, weekday: weekday, yamam: i)
                yamams.append(Yamam(index: i, isNight: isNight, start: s, end: e, paksha: paksha, weekday: weekday, activities: acts))
            }
        }
        return DaySchedule(place: place, sunrise: sunrise, sunset: sunset, nextSunrise: nextSunrise, weekday: weekday, yamams: yamams)
    }

    /// The Vedic day that contains the instant `now` (before sunrise it is still the previous day).
    public static func schedule(containing now: Date, place: Place) -> DaySchedule {
        let s = schedule(forCivilDate: now, place: place)
        if now < s.sunrise {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = place.timeZone
            return schedule(forCivilDate: cal.date(byAdding: .day, value: -1, to: now)!, place: place)
        }
        if now >= s.nextSunrise {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = place.timeZone
            return schedule(forCivilDate: cal.date(byAdding: .day, value: 1, to: now)!, place: place)
        }
        return s
    }

    /// Birth bird computed from birth date-time (Moon's nakshatra and the fortnight at birth).
    public static func birthBird(born: Date) -> (bird: Bird, nakshatra: Nakshatra, paksha: Paksha) {
        let n = Astronomy.nakshatra(born)
        let p = Astronomy.paksha(born)
        return (PanchapakshiRules.birthBird(nakshatra: n, paksha: p), n, p)
    }
}

// MARK: - Ratings

public enum Rating: Int, Comparable, Sendable {
    case avoid = 1, weak, fair, good, excellent

    public static func < (a: Rating, b: Rating) -> Bool { a.rawValue < b.rawValue }

    public var label: String {
        switch self {
        case .avoid: "Avoid"
        case .weak: "Weak"
        case .fair: "Fair"
        case .good: "Good"
        case .excellent: "Excellent"
        }
    }

    /// Combine the yamam's main activity with the sub-period activity.
    public static func of(main: Activity, sub: Activity, isPaduDay: Bool = false) -> Rating {
        let score = Double(main.strength) * 0.65 + Double(sub.strength) * 0.35 - (isPaduDay ? 1.0 : 0)
        switch score {
        case 4.4...: return .excellent
        case 3.6..<4.4: return .good
        case 2.7..<3.6: return .fair
        case 1.8..<2.7: return .weak
        default: return .avoid
        }
    }
}

public struct Window: Hashable, Sendable {
    public let start: Date
    public let end: Date
    public let main: Activity
    public let sub: Activity
    public let rating: Rating
    public let isNight: Bool
}

public extension DaySchedule {
    /// Every sub-period of the day for a bird, with its rating.
    func windows(for bird: Bird) -> [Window] {
        let padu = paduBird() == bird
        return yamams.flatMap { y in
            y.subPeriods(for: bird).map { sp in
                let main = y.activity(of: bird)
                return Window(start: sp.start, end: sp.end, main: main, sub: sp.activity,
                              rating: Rating.of(main: main, sub: sp.activity, isPaduDay: padu), isNight: y.isNight)
            }
        }
    }

    /// The best windows of the day (Good or better), merged when adjacent.
    func bestWindows(for bird: Bird, minimum: Rating = .good) -> [Window] {
        var out: [Window] = []
        for w in windows(for: bird) where w.rating >= minimum {
            if let last = out.last, last.end == w.start, last.main == w.main {
                out[out.count - 1] = Window(start: last.start, end: w.end, main: last.main, sub: max(last.sub.strength, w.sub.strength) == last.sub.strength ? last.sub : w.sub,
                                            rating: max(last.rating, w.rating), isNight: last.isNight)
            } else {
                out.append(w)
            }
        }
        return out
    }
}
