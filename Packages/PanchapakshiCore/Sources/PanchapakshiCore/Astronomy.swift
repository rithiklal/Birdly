import Foundation

/// Compact solar and lunar positions (after Meeus, "Astronomical Algorithms").
/// Accurate to roughly 0.01° for the Sun and 0.05° for the Moon, which is
/// ample for tithi (12°) and nakshatra (13°20') work.
public enum Astronomy {
    static let deg = Double.pi / 180

    public static func julianDay(_ date: Date) -> Double {
        date.timeIntervalSince1970 / 86400 + 2440587.5
    }

    static func centuries(_ jd: Double) -> Double { (jd - 2451545.0) / 36525 }

    static func norm(_ x: Double) -> Double {
        let r = x.truncatingRemainder(dividingBy: 360)
        return r < 0 ? r + 360 : r
    }

    /// Apparent geocentric ecliptic longitude of the Sun (tropical, degrees).
    public static func sunLongitude(_ date: Date) -> Double {
        let t = centuries(julianDay(date))
        let l0 = 280.46646 + 36000.76983 * t + 0.0003032 * t * t
        let m = (357.52911 + 35999.05029 * t - 0.0001537 * t * t) * deg
        let c = (1.914602 - 0.004817 * t - 0.000014 * t * t) * sin(m)
            + (0.019993 - 0.000101 * t) * sin(2 * m) + 0.000289 * sin(3 * m)
        let omega = (125.04 - 1934.136 * t) * deg
        return norm(l0 + c - 0.00569 - 0.00478 * sin(omega))
    }

    /// Geocentric ecliptic longitude of the Moon (tropical, degrees).
    public static func moonLongitude(_ date: Date) -> Double {
        let t = centuries(julianDay(date))
        let lp = 218.3164477 + 481267.88123421 * t - 0.0015786 * t * t + t * t * t / 538841
        let d = 297.8501921 + 445267.1114034 * t - 0.0018819 * t * t + t * t * t / 545868
        let m = 357.5291092 + 35999.0502909 * t - 0.0001536 * t * t
        let mp = 134.9633964 + 477198.8675055 * t + 0.0087414 * t * t + t * t * t / 69699
        let f = 93.2720950 + 483202.0175233 * t - 0.0036539 * t * t
        let a1 = 119.75 + 131.849 * t
        let a2 = 53.09 + 479264.290 * t
        let e = 1 - 0.002516 * t - 0.0000074 * t * t
        // (D, M, M', F, coefficient in 1e-6 degrees)
        let terms: [(Double, Double, Double, Double, Double)] = [
            (0, 0, 1, 0, 6288774), (2, 0, -1, 0, 1274027), (2, 0, 0, 0, 658314),
            (0, 0, 2, 0, 213618), (0, 1, 0, 0, -185116), (0, 0, 0, 2, -114332),
            (2, 0, -2, 0, 58793), (2, -1, -1, 0, 57066), (2, 0, 1, 0, 53322),
            (2, -1, 0, 0, 45758), (0, 1, -1, 0, -40923), (1, 0, 0, 0, -34720),
            (0, 1, 1, 0, -30383), (2, 0, 0, -2, 15327), (0, 0, 1, 2, -12528),
            (0, 0, 1, -2, 10980), (4, 0, -1, 0, 10675), (0, 0, 3, 0, 10034),
            (4, 0, -2, 0, 8548), (2, 1, -1, 0, -7888), (2, 1, 0, 0, -6766),
            (1, 0, -1, 0, -5163), (1, 1, 0, 0, 4987), (2, -1, 1, 0, 4036),
            (2, 0, 2, 0, 3994), (4, 0, 0, 0, 3861), (2, 0, -3, 0, 3665),
            (0, 1, -2, 0, -2689), (2, 0, -1, 2, -2602), (2, -1, -2, 0, 2390),
            (1, 0, 1, 0, -2348), (2, -2, 0, 0, 2236), (0, 1, 2, 0, -2120),
            (0, 2, 0, 0, -2069), (2, -2, -1, 0, 2048), (2, 0, 1, -2, -1773),
            (2, 0, 0, 2, -1595), (4, -1, -1, 0, 1215), (0, 0, 2, 2, -1110),
            (3, 0, -1, 0, -892), (2, 1, 1, 0, -810), (4, -1, -2, 0, 759),
            (0, 2, -1, 0, -713), (2, 2, -1, 0, -700), (2, 1, -2, 0, 691),
            (2, -1, 0, -2, 596), (4, 0, 1, 0, 549), (0, 0, 4, 0, 537),
            (4, -1, 0, 0, 520), (1, 0, -2, 0, -487)
        ]
        var sum = 0.0
        for (cd, cm, cmp, cf, coeff) in terms {
            var c = coeff
            if abs(cm) == 1 { c *= e } else if abs(cm) == 2 { c *= e * e }
            sum += c * sin((cd * d + cm * m + cmp * mp + cf * f) * deg)
        }
        sum += 3958 * sin(a1 * deg) + 1962 * sin((lp - f) * deg) + 318 * sin(a2 * deg)
        let omega = (125.04 - 1934.136 * t) * deg
        return norm(lp + sum / 1_000_000 - 0.00478 * sin(omega))
    }

    /// Lahiri (Chitrapaksha) ayanamsa in degrees.
    public static func lahiriAyanamsa(_ date: Date) -> Double {
        let years = (julianDay(date) - 2451545.0) / 365.25
        return 23.85306 + 0.0139667 * years
    }

    /// Moon–Sun elongation in degrees (0 = new moon, 180 = full moon).
    public static func elongation(_ date: Date) -> Double {
        norm(moonLongitude(date) - sunLongitude(date))
    }

    /// Tithi index 0...29 (0 = Shukla Pratipada, 15 = Krishna Pratipada).
    public static func tithi(_ date: Date) -> Int { min(29, Int(elongation(date) / 12)) }

    public static func paksha(_ date: Date) -> Paksha { elongation(date) < 180 ? .shukla : .krishna }

    /// Sidereal (Lahiri) nakshatra of the Moon.
    public static func nakshatra(_ date: Date) -> Nakshatra {
        let sid = norm(moonLongitude(date) - lahiriAyanamsa(date))
        return Nakshatra(index: Int(sid / (360.0 / 27)))
    }

    // MARK: Sunrise and sunset

    /// Altitude of the Sun's centre in degrees.
    static func sunAltitude(_ date: Date, latitude: Double, longitude: Double) -> Double {
        let jd = julianDay(date)
        let t = centuries(jd)
        let lambda = sunLongitude(date) * deg
        let eps = (23.439291 - 0.0130042 * t) * deg
        let ra = atan2(cos(eps) * sin(lambda), cos(lambda))
        let dec = asin(sin(eps) * sin(lambda))
        let gmst = norm(280.46061837 + 360.98564736629 * (jd - 2451545.0))
        let h = (gmst + longitude) * deg - ra
        let phi = latitude * deg
        return asin(sin(phi) * sin(dec) + cos(phi) * cos(dec) * cos(h)) / deg
    }

    /// Sunrise and sunset (upper limb, standard refraction) for the civil day containing `date`.
    /// Returns nil for an event that does not happen (polar day or night).
    public static func sunEvents(on date: Date, latitude: Double, longitude: Double, timeZone: TimeZone) -> (rise: Date?, set: Date?) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let start = cal.startOfDay(for: date)
        let horizon = -0.833
        let step: TimeInterval = 600
        var rise: Date?
        var set: Date?
        var prevT = start
        var prevAlt = sunAltitude(prevT, latitude: latitude, longitude: longitude) - horizon
        var t = start.addingTimeInterval(step)
        let end = start.addingTimeInterval(86400 + step)
        while t <= end, rise == nil || set == nil {
            let alt = sunAltitude(t, latitude: latitude, longitude: longitude) - horizon
            if prevAlt < 0, alt >= 0, rise == nil {
                rise = refine(prevT, t, latitude, longitude, horizon)
            } else if prevAlt >= 0, alt < 0, set == nil {
                set = refine(prevT, t, latitude, longitude, horizon)
            }
            prevT = t
            prevAlt = alt
            t = t.addingTimeInterval(step)
        }
        // Keep only events that fall on this civil day.
        let dayEnd = start.addingTimeInterval(86400)
        if let r = rise, r >= dayEnd { rise = nil }
        if let s = set, s >= dayEnd { set = nil }
        return (rise, set)
    }

    private static func refine(_ a: Date, _ b: Date, _ lat: Double, _ lon: Double, _ horizon: Double) -> Date {
        var lo = a, hi = b
        let loSign = sunAltitude(lo, latitude: lat, longitude: lon) - horizon < 0
        for _ in 0..<20 {
            let mid = Date(timeIntervalSince1970: (lo.timeIntervalSince1970 + hi.timeIntervalSince1970) / 2)
            let below = sunAltitude(mid, latitude: lat, longitude: lon) - horizon < 0
            if below == loSign { lo = mid } else { hi = mid }
        }
        return lo
    }
}
