import XCTest
@testable import PanchapakshiCore

final class RulesTests: XCTestCase {
    private func parse(_ s: String) -> [Bird: Activity] {
        let b: [Character: Bird] = ["V": .vulture, "A": .owl, "K": .crow, "C": .cock, "M": .peacock]
        let a: [Character: Activity] = ["U": .eat, "N": .walk, "R": .rule, "T": .sleep, "D": .die]
        var out: [Bird: Activity] = [:]
        for pair in s.split(separator: " ") { out[b[pair.first!]!] = a[pair.last!]! }
        return out
    }

    /// Cases quoted directly from the verses of Bhogar's Panchapakshi.
    func testVerseCases() {
        let cases: [(Paksha, Bool, Weekday, Int, String)] = [
            (.shukla, false, .sunday, 1, "V:U A:N K:R C:T M:D"), (.shukla, false, .sunday, 2, "M:U V:N A:R K:T C:D"),
            (.shukla, false, .sunday, 5, "A:U K:N C:R M:T V:D"), (.shukla, false, .thursday, 1, "K:U C:N M:R V:T A:D"),
            (.shukla, false, .saturday, 5, "V:U A:N K:R C:T M:D"), (.shukla, true, .sunday, 1, "K:U A:N V:R M:T C:D"),
            (.shukla, true, .sunday, 4, "C:U K:N A:R V:T M:D"), (.shukla, true, .friday, 1, "V:U M:N C:R K:T A:D"),
            (.krishna, false, .monday, 1, "M:U C:R K:D A:N V:T"), (.krishna, false, .monday, 5, "K:U A:R V:D M:N C:T"),
            (.krishna, false, .wednesday, 1, "K:U A:R V:D M:N C:T"), (.krishna, false, .friday, 1, "V:U M:R C:D K:N A:T"),
            (.krishna, true, .monday, 1, "C:U M:R V:D A:N K:T"), (.krishna, true, .monday, 4, "A:U K:R C:D M:N V:T"),
            (.krishna, true, .thursday, 1, "K:U C:R M:D V:N A:T"), (.krishna, true, .friday, 1, "M:U V:R A:D K:N C:T")
        ]
        for (p, n, w, y, exp) in cases {
            XCTAssertEqual(PanchapakshiRules.activities(paksha: p, isNight: n, weekday: w, yamam: y - 1), parse(exp), "\(p) \(n) \(w) \(y)")
        }
    }

    func testEveryYamamIsPermutation() {
        for p in Paksha.allCases { for n in [false, true] { for w in Weekday.allCases { for y in 0..<5 {
            let acts = PanchapakshiRules.activities(paksha: p, isNight: n, weekday: w, yamam: y)
            XCTAssertEqual(Set(acts.values), Set(Activity.allCases))
            XCTAssertEqual(acts.count, 5)
        } } } }
    }

    func testSubPeriodsSumToSix() {
        for p in Paksha.allCases { for n in [false, true] {
            XCTAssertEqual(PanchapakshiRules.subPeriodPattern(paksha: p, isNight: n).map(\.1).reduce(0, +), 6, accuracy: 1e-9)
        } }
    }

    func testFriendsAndEnemiesAreDisjoint() {
        for p in Paksha.allCases { for b in Bird.allCases {
            let f = Set(PanchapakshiRules.friends(of: b, paksha: p)), e = Set(PanchapakshiRules.enemies(of: b, paksha: p))
            XCTAssertTrue(f.isDisjoint(with: e)); XCTAssertFalse(f.contains(b)); XCTAssertFalse(e.contains(b))
        } }
    }

    func testBirthBirdCoversAllStars() {
        for p in Paksha.allCases {
            let counts = Dictionary(grouping: Nakshatra.all) { PanchapakshiRules.birthBird(nakshatra: $0, paksha: p) }.mapValues(\.count)
            XCTAssertEqual(counts.values.reduce(0, +), 27)
            XCTAssertEqual(counts.count, 5)
        }
    }

    func testScheduleChennai() {
        var c = DateComponents(); c.year = 2026; c.month = 12; c.day = 13; c.hour = 9
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        let s = PanchapakshiEngine.schedule(forCivilDate: cal.date(from: c)!, place: .chennai)
        XCTAssertEqual(s.yamams.count, 10)
        XCTAssertEqual(s.weekday, .sunday)
        let riseH = cal.component(.hour, from: s.sunrise), riseM = cal.component(.minute, from: s.sunrise)
        XCTAssertEqual(riseH, 6); XCTAssertTrue((15...30).contains(riseM), "sunrise \(riseH):\(riseM)")
        for y in s.yamams { let subs = y.subPeriods(for: .owl); XCTAssertEqual(subs.first!.start, y.start); XCTAssertEqual(subs.last!.end, y.end) }
    }
}
