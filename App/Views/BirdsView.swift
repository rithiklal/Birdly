import SwiftUI
import PanchapakshiCore

struct BirdsView: View {
    @Environment(AppState.self) private var app
    @State private var detail: Bird?

    var body: some View {
        NavigationStack {
            let paksha = Astronomy.paksha(.now)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("\(paksha.name) relationships shown")
                        .font(.subheadline).foregroundStyle(Theme.muted)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach(Bird.allCases) { b in
                            Button { detail = b } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    BirdGlyph(bird: b, size: 54)
                                    Text(b.name).font(.display(19))
                                    Text("\(b.tamilName) · \(b.element)").font(.footnote).foregroundStyle(Theme.muted)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .card(padding: 14)
                                .overlay(alignment: .topTrailing) {
                                    if b == app.bird { Text("You").font(.caption2.weight(.bold)).padding(10).foregroundStyle(Theme.gold) }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(text: "The five activities")
                        ForEach(Activity.allCases, id: \.self) { a in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                ActivityChip(activity: a).frame(width: 86, alignment: .leading)
                                Text(a.meaning).font(.footnote).foregroundStyle(Theme.ink.opacity(0.85))
                            }
                        }
                    }
                    .card()

                    NavigationLink {
                        AboutView()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("About Panchapakshi").font(.display(18))
                                Text("The tradition, and how the app calculates").font(.footnote).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
                        }
                        .card()
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
            .foregroundStyle(Theme.ink)
            .background(AppBackground())
            .navigationTitle("The five birds")
            .sheet(item: $detail) { BirdDetailView(bird: $0) }
        }
    }
}

struct BirdDetailView: View {
    let bird: Bird
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let paksha = Astronomy.paksha(.now)
        let friends = PanchapakshiRules.friends(of: bird, paksha: paksha)
        let enemies = PanchapakshiRules.enemies(of: bird, paksha: paksha)
        let weak = Weekday.allCases.filter { PanchapakshiRules.paduBird(weekday: $0, paksha: paksha) == bird }
        ScrollView {
            VStack(spacing: 14) {
                BirdGlyph(bird: bird, size: 110)
                    .padding(.top, 24)
                    .background(Circle().fill(RadialGradient(colors: [bird.color.opacity(0.25), .clear], center: .center, startRadius: 0, endRadius: 90)).frame(width: 180, height: 180))
                VStack(spacing: 2) {
                    Text(bird.name).font(.display(32))
                    Text(bird.tamilName).foregroundStyle(Theme.muted)
                }
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    fact("Element", bird.element)
                    fact("Direction", bird.direction)
                    fact("Colour", bird.colourName)
                    fact("Metal", bird.metal)
                    fact("Name sound, Shukla", bird.vowel(in: .shukla).label)
                    fact("Name sound, Krishna", bird.vowel(in: .krishna).label)
                }
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(text: "In \(paksha.name)")
                    relation("Friends", friends)
                    relation("Enemies", enemies)
                    HStack(alignment: .firstTextBaseline) {
                        Text("Powerless").font(.footnote).foregroundStyle(Theme.muted).frame(width: 78, alignment: .leading)
                        Text(weak.map(\.name).joined(separator: ", ")).font(.subheadline)
                    }
                    Text("Act when your bird's friends are strong, and avoid moments when its enemies rule. On its powerless day (padu), keep plans light.")
                        .font(.footnote).foregroundStyle(Theme.muted)
                }
                .card()
                Button("Done") { dismiss() }
                    .buttonStyle(PrimaryButtonStyle())
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .foregroundStyle(Theme.ink)
        .background(AppBackground())
        .presentationDragIndicator(.visible)
    }

    private func fact(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(Theme.muted)
            Text(value).font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Theme.card2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func relation(_ label: String, _ birds: [Bird]) -> some View {
        HStack(spacing: 8) {
            Text(label).font(.footnote).foregroundStyle(Theme.muted).frame(width: 78, alignment: .leading)
            ForEach(birds) { b in
                Pill { BirdGlyph(bird: b, size: 18); Text(b.name) }
            }
        }
    }
}

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                block("What is Panchapakshi?", """
                Panchapakshi Shastra, "the science of the five birds", is a Tamil Siddha system of timing attributed to the sage Bhogar. Each person belongs to one of five birds: Vulture, Owl, Crow, Cock or Peacock. Through every day and night, each bird passes through five activities: Ruling, Eating, Walking, Sleeping and Dying. Acting when your bird is strong is said to bring success; acting when it is weak brings delay.
                """)
                block("Days, nights and yamams", """
                The day runs from sunrise to sunset and the night from sunset to the next sunrise. Each half is divided into five equal yamams, so their length changes with the season and your location. Inside every yamam each bird has a main activity, and the yamam is split again into five sub-periods. The order and length of the sub-periods follow the classical tables for the bright (Shukla) and dark (Krishna) fortnights.
                """)
                block("How this app calculates", """
                • Sunrise and sunset are calculated for your exact location, using the Sun's upper limb and standard refraction.
                • The fortnight comes from the Moon's position relative to the Sun at the start of each yamam: waxing is Shukla, waning is Krishna.
                • The weekday changes at sunrise, as in the traditional calendar, so the hours before dawn belong to the previous day.
                • Your birth bird comes from the Moon's nakshatra at birth (Lahiri ayanamsa) and the fortnight you were born in.
                • Ratings combine the yamam's main activity with the sub-period's activity. On your bird's powerless (padu) day, every rating is lowered by one step.
                """)
                block("A note on use", """
                Panchapakshi is a traditional practice. This app presents its timings for cultural, spiritual and personal guidance. It is not a substitute for professional advice on health, money or legal matters.
                """)
            }
            .padding(20)
        }
        .foregroundStyle(Theme.ink)
        .background(AppBackground())
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func block(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.display(20))
            Text(text).font(.callout).foregroundStyle(Theme.ink.opacity(0.88)).lineSpacing(3)
        }
        .card()
    }
}
