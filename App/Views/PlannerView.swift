import SwiftUI
import PanchapakshiCore

struct PlannerView: View {
    @Environment(AppState.self) private var app
    @Environment(Store.self) private var store
    @State private var selected = Calendar.current.startOfDay(for: .now)
    @State private var night = false
    @State private var expanded: String?
    @State private var showPaywall = false
    @State private var showCalendar = false

    private var place: Place { app.effectivePlace }

    private var week: [Date] {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = place.timeZone
        let start = cal.startOfDay(for: .now)
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    private func isToday(_ d: Date) -> Bool {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = place.timeZone
        return cal.isDate(d, inSameDayAs: .now)
    }

    var body: some View {
        NavigationStack {
            let schedule = isToday(selected)
                ? PanchapakshiEngine.schedule(containing: .now, place: place)
                : PanchapakshiEngine.schedule(forCivilDate: selected.addingTimeInterval(12 * 3600), place: place)
            let bird = app.bird
            let tz = place.timeZone
            let padu = schedule.paduBird() == bird
            let best = schedule.bestWindows(for: bird, minimum: .excellent)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Plan around your \(bird.name)'s strongest hours")
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)

                    HStack(spacing: 6) {
                        ForEach(week, id: \.self) { day in
                            let locked = !isToday(day) && !store.isPro
                            let on = Calendar.current.isDate(day, inSameDayAs: selected)
                            Button {
                                if locked { showPaywall = true } else { selected = day; expanded = nil }
                            } label: {
                                VStack(spacing: 2) {
                                    Text(day.formatted(Date.FormatStyle().weekday(.abbreviated)))
                                        .font(.caption2)
                                    Text(day.formatted(Date.FormatStyle().day()))
                                        .font(.headline)
                                    Image(systemName: "lock.fill").font(.system(size: 8))
                                        .opacity(locked ? 0.7 : 0)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(on ? Theme.gold : Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .foregroundStyle(on ? Theme.onChip : Theme.ink)
                                .opacity(locked ? 0.6 : 1)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(day.formatted(date: .complete, time: .omitted) + (locked ? ", Pro" : ""))
                        }
                    }

                    if padu {
                        Label("Your \(bird.name) is the padu bird this \(schedule.weekday.name): ratings are lowered all day.", systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .card(fill: Theme.danger.opacity(0.14))
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(text: "Best windows")
                        if best.isEmpty {
                            Text("No excellent windows on this day. Look for Good ones in the yamams below.")
                                .font(.footnote).foregroundStyle(Theme.muted)
                        } else {
                            ForEach(best, id: \.start) { w in
                                HStack {
                                    RatingChip(rating: w.rating)
                                    Text("\(w.start.time(in: tz)) – \(w.end.time(in: tz))")
                                        .font(.subheadline.weight(.semibold)).monospacedDigit()
                                    Spacer()
                                    Text(w.isNight ? "Night" : "Day").font(.footnote).foregroundStyle(Theme.muted)
                                }
                            }
                        }
                    }
                    .card()

                    Picker("Half", selection: $night) {
                        Text("Day · \(schedule.sunrise.time(in: tz))").tag(false)
                        Text("Night · \(schedule.sunset.time(in: tz))").tag(true)
                    }
                    .pickerStyle(.segmented)

                    ForEach(night ? schedule.nightYamams : schedule.dayYamams) { y in
                        YamamCard(yamam: y, bird: bird, tz: tz, isPadu: padu, expanded: expanded == y.id)
                            .onTapGesture {
                                withAnimation(.snappy) { expanded = expanded == y.id ? nil : y.id }
                            }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
            .foregroundStyle(Theme.ink)
            .background(AppBackground())
            .navigationTitle("Planner")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if store.isPro { showCalendar = true } else { showPaywall = true }
                    } label: { Image(systemName: "calendar.badge.clock") }
                    .accessibilityLabel("Pick any date")
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showCalendar) {
                NavigationStack {
                    DatePicker("Date", selection: $selected,
                               in: Calendar.current.startOfDay(for: .now)...Date.now.addingTimeInterval(366 * 86400),
                               displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .padding()
                        .navigationTitle("Pick a date")
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showCalendar = false } } }
                }
                .presentationDetents([.medium, .large])
            }
        }
    }
}

private struct YamamCard: View {
    let yamam: Yamam
    let bird: Bird
    let tz: TimeZone
    let isPadu: Bool
    let expanded: Bool

    var body: some View {
        let main = yamam.activity(of: bird)
        let subs = yamam.subPeriods(for: bird)
        let total = yamam.end.timeIntervalSince(yamam.start)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Yamam \(yamam.index + 1)").font(.subheadline.weight(.semibold))
                    Text("\(yamam.start.time(in: tz)) – \(yamam.end.time(in: tz))")
                        .font(.footnote).foregroundStyle(Theme.muted).monospacedDigit()
                }
                Spacer()
                ActivityChip(activity: main)
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.muted)
                    .rotationEffect(.degrees(expanded ? 180 : 0))
            }
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(subs, id: \.start) { sp in
                        Rectangle()
                            .fill(Rating.of(main: main, sub: sp.activity, isPaduDay: isPadu).color)
                            .frame(width: max(2, (geo.size.width - 8) * sp.end.timeIntervalSince(sp.start) / total))
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 8)
            if expanded {
                VStack(spacing: 8) {
                    ForEach(subs, id: \.start) { sp in
                        let r = Rating.of(main: main, sub: sp.activity, isPaduDay: isPadu)
                        HStack {
                            Text(sp.start.time(in: tz)).monospacedDigit().frame(width: 76, alignment: .leading)
                            Text(sp.activity.name)
                            Spacer()
                            Text(r.label).fontWeight(.semibold).foregroundStyle(r.color)
                        }
                        .font(.footnote)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .card()
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(expanded ? "Hide sub-periods" : "Show sub-periods")
    }
}
