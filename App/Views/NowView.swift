import SwiftUI
import PanchapakshiCore

struct NowView: View {
    @Environment(AppState.self) private var app
    @State private var showLocation = false

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 30)) { context in
                NowContent(now: context.date, bird: app.bird, place: app.effectivePlace, profileName: app.activeProfile?.name)
            }
            .background(AppBackground())
            .navigationTitle("Now")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showLocation = true
                    } label: {
                        Label(app.effectivePlace.name, systemImage: "location.fill")
                            .labelStyle(.titleAndIcon)
                            .font(.footnote.weight(.medium))
                    }
                    .accessibilityLabel("Change location, now \(app.effectivePlace.name)")
                }
            }
            .sheet(isPresented: $showLocation) { LocationPickerView() }
        }
    }
}

private struct NowContent: View {
    let now: Date
    let bird: Bird
    let place: Place
    let profileName: String?

    var body: some View {
        let schedule = PanchapakshiEngine.schedule(containing: now, place: place)
        let tz = place.timeZone
        let elong = Astronomy.elongation(now)
        let yamam = schedule.yamam(at: now) ?? schedule.yamams[0]
        let subs = yamam.subPeriods(for: bird)
        let sub = subs.first { $0.contains(now) } ?? subs[0]
        let isPadu = schedule.paduBird() == bird
        let main = yamam.activity(of: bird)
        let rating = Rating.of(main: main, sub: sub.activity, isPaduDay: isPadu)
        let next = nextExcellent(after: now, from: schedule)
        let who = profileName.map { $0 == "Me" ? "Your" : "\($0)'s" } ?? "Your"

        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("\(now.dayTitle(in: tz)) · \(place.name)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            Pill {
                                MoonPhase(elongation: elong)
                                Text("\(Astronomy.paksha(now) == .shukla ? "Shukla" : "Krishna") paksha · \(TithiName.name(Astronomy.tithi(now)))")
                            }
                            Pill { Image(systemName: "sunrise.fill").foregroundStyle(Theme.gold); Text(schedule.sunrise.time(in: tz)) }
                            Pill { Image(systemName: "sunset.fill").foregroundStyle(Theme.gold); Text(schedule.sunset.time(in: tz)) }
                        }
                    }
                }

                if isPadu {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(who) \(bird.name) is powerless today")
                            .font(.subheadline.weight(.semibold))
                        Text("It is the day's padu bird for this \(schedule.weekday.name). Keep plans light; every rating today is lowered by one step.")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink.opacity(0.85))
                    }
                    .card(fill: Theme.danger.opacity(0.14))
                }

                VStack(spacing: 6) {
                    BirdRing(bird: bird, yamam: yamam, now: now)
                        .padding(.bottom, 6)
                    Text("\(who) \(bird.name) is")
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                    Text(main.name)
                        .font(.display(36))
                        .foregroundStyle(main.color)
                        .contentTransition(.numericText())
                    Text("\(yamam.isNight ? "Night" : "Day") yamam \(yamam.index + 1) · \(yamam.start.time(in: tz)) – \(yamam.end.time(in: tz))")
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                        .monospacedDigit()
                    HStack(spacing: 8) {
                        Text("Sub-period \(sub.activity.name.lowercased()) until \(sub.end.time(in: tz))")
                            .font(.footnote)
                            .monospacedDigit()
                        RatingChip(rating: rating)
                    }
                    .padding(.top, 6)
                }
                .frame(maxWidth: .infinity)
                .card(padding: 18, fill: LinearGradient(colors: [Theme.card2, Theme.card], startPoint: .top, endPoint: .bottom))

                HStack(spacing: 12) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(Rating.excellent.color)
                        .frame(width: 38, height: 38)
                        .background(Theme.card2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        if let next {
                            let live = next.start <= now
                            Text(live ? "Excellent window now" : "Next excellent window")
                                .font(.footnote).foregroundStyle(Theme.muted)
                            Text("\(next.start.time(in: tz)) – \(next.end.time(in: tz))")
                                .font(.headline).monospacedDigit()
                            if !live {
                                Text("in \(next.start.timeIntervalSince(now).countdown)")
                                    .font(.footnote).foregroundStyle(Theme.muted)
                            }
                        } else {
                            Text("No excellent window in the next day").font(.subheadline)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .card()

                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "The five birds now")
                    ForEach(Bird.allCases) { b in
                        HStack(spacing: 12) {
                            GlyphTile(bird: b)
                            VStack(alignment: .leading, spacing: 1) {
                                HStack(spacing: 4) {
                                    Text(b.name).font(.subheadline.weight(.semibold))
                                    if b == bird { Text("· you").font(.footnote).foregroundStyle(Theme.muted) }
                                }
                                Text(b.tamilName).font(.footnote).foregroundStyle(Theme.muted)
                            }
                            Spacer(minLength: 0)
                            ActivityChip(activity: yamam.activity(of: b))
                        }
                    }
                }
                .card()

                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(text: "\(who) \(bird.name) today")
                    DayStrip(schedule: schedule, bird: bird, now: now)
                    ActivityLegend()
                }
                .card()

                Text("Timings for \(place.name). Based on the classical Panchapakshi Shastra.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .foregroundStyle(Theme.ink)
    }

    private func nextExcellent(after now: Date, from schedule: DaySchedule) -> Window? {
        let tomorrow = PanchapakshiEngine.schedule(forCivilDate: schedule.nextSunrise.addingTimeInterval(3600), place: place)
        let windows = schedule.bestWindows(for: bird, minimum: .excellent) + tomorrow.bestWindows(for: bird, minimum: .excellent)
        return windows.first { $0.end > now }
    }
}
