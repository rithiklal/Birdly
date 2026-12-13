import SwiftUI
import PanchapakshiCore

/// Works out a person's bird by birth details, birth star or name sound.
struct FindBirdForm: View {
    enum Method: String, CaseIterable, Identifiable {
        case birth = "Birth details", star = "Birth star", name = "Name"
        var id: String { rawValue }
    }

    @Binding var name: String
    @Binding var result: (bird: Bird, source: String)?
    var defaultPlace: Place

    @State private var method: Method = .birth
    @State private var born = Calendar.current.date(from: DateComponents(year: 1990, month: 1, day: 1, hour: 6)) ?? .now
    @State private var birthPlace: Place?
    @State private var showPlacePicker = false
    @State private var star = 0
    @State private var paksha: Paksha = .shukla
    @State private var sound: NameSound = .a

    private var place: Place { birthPlace ?? defaultPlace }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField("Name", text: $name)
                .textInputAutocapitalization(.words)
                .padding(12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Picker("Method", selection: $method) {
                ForEach(Method.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            Group {
                switch method {
                case .birth:
                    VStack(alignment: .leading, spacing: 10) {
                        DatePicker("Born", selection: $born, in: ...Date.now, displayedComponents: [.date, .hourAndMinute])
                            .environment(\.timeZone, place.timeZone)
                        Button {
                            showPlacePicker = true
                        } label: {
                            HStack {
                                Text("Birth place")
                                Spacer()
                                Text(place.name).foregroundStyle(Theme.muted)
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                        .buttonStyle(.plain)
                        Text("The time is read in the birth place's time zone. If you don't know the exact time, the bird may still be right; check it against your birth star.")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                case .star:
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("Birth star", selection: $star) {
                            ForEach(Nakshatra.all) { Text($0.name).tag($0.index) }
                        }
                        .pickerStyle(.menu)
                        Picker("Fortnight at birth", selection: $paksha) {
                            Text("Shukla (waxing)").tag(Paksha.shukla)
                            Text("Krishna (waning)").tag(Paksha.krishna)
                        }
                        .pickerStyle(.segmented)
                    }
                case .name:
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Pick the vowel sound of the first syllable of the name, e.g. Ri-thik → I.")
                            .font(.caption).foregroundStyle(Theme.muted)
                        Picker("Name sound", selection: $sound) {
                            ForEach(NameSound.allCases, id: \.self) { s in
                                Text("\(s.label)  ·  \(s.examples)").tag(s)
                            }
                        }
                        .pickerStyle(.menu)
                        Picker("Fortnight at birth", selection: $paksha) {
                            Text("Shukla (waxing)").tag(Paksha.shukla)
                            Text("Krishna (waning)").tag(Paksha.krishna)
                        }
                        .pickerStyle(.segmented)
                    }
                }
            }
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .onAppear(perform: compute)
        .onChange(of: method) { compute() }
        .onChange(of: born) { compute() }
        .onChange(of: birthPlace) { compute() }
        .onChange(of: star) { compute() }
        .onChange(of: paksha) { compute() }
        .onChange(of: sound) { compute() }
        .sheet(isPresented: $showPlacePicker) {
            LocationSearchSheet(title: "Birth place") { birthPlace = $0 }
        }
    }

    private func compute() {
        switch method {
        case .birth:
            let r = PanchapakshiEngine.birthBird(born: born)
            result = (r.bird, "Born under \(r.nakshatra.name) · \(r.paksha == .shukla ? "Shukla" : "Krishna") paksha")
        case .star:
            let n = Nakshatra(index: star)
            result = (PanchapakshiRules.birthBird(nakshatra: n, paksha: paksha), "Birth star \(n.name) · \(paksha == .shukla ? "Shukla" : "Krishna") paksha")
        case .name:
            result = (PanchapakshiRules.birthBird(nameSound: sound, paksha: paksha), "Name sound \(sound.label) · \(paksha == .shukla ? "Shukla" : "Krishna") paksha")
        }
    }
}

/// Sheet used from Profile to add or edit a person.
struct EditProfileView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    var editing: Profile?

    @State private var name = ""
    @State private var result: (bird: Bird, source: String)?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    FindBirdForm(name: $name, result: $result, defaultPlace: app.effectivePlace)
                    if let result {
                        BirdResultCard(bird: result.bird, source: result.source)
                    }
                }
                .padding(18)
            }
            .foregroundStyle(Theme.ink)
            .background(AppBackground())
            .navigationTitle(editing == nil ? "Add a person" : "Change bird")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let result else { return }
                        var p = editing ?? Profile(name: "", bird: result.bird, source: "")
                        p.name = name.trimmingCharacters(in: .whitespaces).isEmpty ? "Me" : name
                        p.bird = result.bird
                        p.source = result.source
                        app.upsert(p)
                        dismiss()
                    }
                    .disabled(result == nil)
                }
            }
            .onAppear { name = editing?.name ?? "" }
        }
    }
}

struct BirdResultCard: View {
    let bird: Bird
    let source: String

    var body: some View {
        HStack(spacing: 14) {
            GlyphTile(bird: bird, size: 64)
            VStack(alignment: .leading, spacing: 2) {
                Text("Bird").font(.footnote).foregroundStyle(Theme.muted)
                Text(bird.name).font(.display(24))
                Text(source).font(.footnote).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
        }
        .card()
        .animation(.snappy, value: bird)
    }
}
