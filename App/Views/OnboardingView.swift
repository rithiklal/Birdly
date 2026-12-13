import SwiftUI
import PanchapakshiCore

struct OnboardingView: View {
    @Environment(AppState.self) private var app
    @StateObject private var location = LocationService()
    @State private var step = 0
    @State private var name = ""
    @State private var result: (bird: Bird, source: String)?
    @State private var showSearch = false

    var body: some View {
        ZStack {
            AppBackground()
            switch step {
            case 0: welcome
            case 1: findBird
            default: reveal
            }
        }
        .foregroundStyle(Theme.ink)
        .animation(.easeInOut, value: step)
        .sheet(isPresented: $showSearch) {
            LocationSearchSheet(title: "Your city", allowsCurrentLocation: false) { place in
                app.place = place
                finish()
            }
        }
    }

    private var welcome: some View {
        VStack(spacing: 18) {
            Spacer()
            HStack(spacing: 8) {
                ForEach(Bird.allCases) { BirdGlyph(bird: $0, size: 50) }
            }
            Text("Live by the five birds")
                .font(.display(36))
                .multilineTextAlignment(.center)
            Text("Panchapakshi divides each day and night into ten periods. Know when your bird rules, and act at your strongest.")
                .font(.body)
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)
            Spacer()
            Button("Find my bird") { step = 1 }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .transition(.opacity)
    }

    private var findBird: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("How shall we find your bird?").font(.display(30))
                Text("Your bird comes from the Moon's star and fortnight at your birth. Birth details are the most accurate.")
                    .font(.subheadline).foregroundStyle(Theme.muted)
                FindBirdForm(name: $name, result: $result, defaultPlace: app.effectivePlace)
                Button("Continue") { step = 2 }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(result == nil)
            }
            .padding(24)
        }
        .transition(.move(edge: .trailing).combined(with: .opacity))
    }

    private var reveal: some View {
        VStack(spacing: 14) {
            Spacer()
            Text("Your bird is").foregroundStyle(Theme.muted)
            if let result {
                BirdGlyph(bird: result.bird, size: 130)
                    .frame(width: 190, height: 190)
                    .background(Circle().fill(RadialGradient(colors: [result.bird.color.opacity(0.3), .clear], center: .center, startRadius: 0, endRadius: 95)))
                    .transition(.scale.combined(with: .opacity))
                Text("The \(result.bird.name)").font(.display(40))
                Text(result.source).font(.subheadline).foregroundStyle(Theme.muted)
            }
            Spacer()
            Text("Timings depend on sunrise where you are.")
                .font(.footnote).foregroundStyle(Theme.muted)
            Button {
                location.requestCurrentPlace { place in
                    app.place = place
                    finish()
                }
            } label: {
                if location.isLocating { ProgressView().tint(Theme.onChip) } else { Text("Use my location") }
            }
            .buttonStyle(PrimaryButtonStyle())
            if let msg = location.errorMessage {
                Text(msg).font(.footnote).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            }
            Button("Search for my city instead") { showSearch = true }
                .font(.subheadline)
                .padding(.top, 4)
        }
        .padding(24)
        .transition(.opacity)
    }

    private func finish() {
        guard let result else { return }
        let profile = Profile(name: name.trimmingCharacters(in: .whitespaces).isEmpty ? "Me" : name,
                              bird: result.bird, source: result.source)
        app.upsert(profile)
        app.hasOnboarded = true
    }
}
