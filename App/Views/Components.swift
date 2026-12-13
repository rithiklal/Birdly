import SwiftUI
import PanchapakshiCore

/// The hero ring: the five sub-periods of the current yamam around the bird.
struct BirdRing: View {
    let bird: Bird
    let yamam: Yamam
    let now: Date
    var size: CGFloat = 210

    var body: some View {
        let subs = yamam.subPeriods(for: bird)
        let total = yamam.end.timeIntervalSince(yamam.start)
        let frac = min(1, max(0, now.timeIntervalSince(yamam.start) / total))
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.06), lineWidth: 2)
                .padding(4)
            ForEach(Array(subs.enumerated()), id: \.offset) { _, sp in
                let a0 = sp.start.timeIntervalSince(yamam.start) / total
                let a1 = sp.end.timeIntervalSince(yamam.start) / total
                Circle()
                    .trim(from: a0 + 0.006, to: max(a0 + 0.008, a1 - 0.006))
                    .stroke(sp.activity.color.opacity(sp.contains(now) ? 1 : 0.35),
                            style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(18)
            }
            Circle()
                .fill(RadialGradient(colors: [bird.color.opacity(0.22), .clear], center: .center, startRadius: 0, endRadius: size * 0.3))
                .padding(size * 0.22)
            BirdGlyph(bird: bird, size: size * 0.46)
            Circle()
                .fill(Color.white)
                .frame(width: 12, height: 12)
                .shadow(color: .white.opacity(0.6), radius: 6)
                .offset(y: -(size / 2 - 4))
                .rotationEffect(.degrees(frac * 360))
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(bird.name) is \(yamam.activity(of: bird).name.lowercased())")
    }
}

/// Ten segments for the Vedic day, coloured by the bird's main activity, with a marker for now.
struct DayStrip: View {
    let schedule: DaySchedule
    let bird: Bird
    let now: Date?

    var body: some View {
        let tz = schedule.place.timeZone
        VStack(spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    HStack(spacing: 2) {
                        ForEach(schedule.yamams) { y in
                            Rectangle()
                                .fill(y.activity(of: bird).color.opacity(y.isNight ? 0.7 : 1))
                                .frame(width: (geo.size.width - 18) * y.end.timeIntervalSince(y.start) / schedule.nextSunrise.timeIntervalSince(schedule.sunrise))
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    if let now, schedule.contains(now) {
                        let x = geo.size.width * now.timeIntervalSince(schedule.sunrise) / schedule.nextSunrise.timeIntervalSince(schedule.sunrise)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(.white)
                            .frame(width: 3, height: geo.size.height + 8)
                            .shadow(color: Theme.bg, radius: 0, x: 2)
                            .offset(x: x - 1.5)
                    }
                }
            }
            .frame(height: 34)
            HStack {
                Text(schedule.sunrise.time(in: tz))
                Spacer()
                Text("Sunset \(schedule.sunset.time(in: tz))")
                Spacer()
                Text(schedule.nextSunrise.time(in: tz))
            }
            .font(.caption2)
            .foregroundStyle(Theme.muted)
        }
    }
}

struct ActivityLegend: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 82), alignment: .leading)], alignment: .leading, spacing: 8) {
            ForEach(Activity.allCases, id: \.self) { a in
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 3).fill(a.color).frame(width: 9, height: 9)
                    Text(a.name).font(.caption2).foregroundStyle(Theme.ink)
                }
            }
        }
    }
}

struct GlyphTile: View {
    let bird: Bird
    var size: CGFloat = 38
    var body: some View {
        BirdGlyph(bird: bird, size: size * 0.74)
            .frame(width: size, height: size)
            .background(Theme.card2, in: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
    }
}

struct ProBadge: View {
    var body: some View {
        Text("PRO")
            .font(.caption2.weight(.heavy))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Theme.gold, in: Capsule())
            .foregroundStyle(Theme.onChip)
    }
}
