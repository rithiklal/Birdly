import SwiftUI
import PanchapakshiCore

struct ProfileView: View {
    @Environment(AppState.self) private var app
    @Environment(Store.self) private var store
    @State private var editing: Profile?
    @State private var adding = false
    @State private var showPaywall = false
    @State private var showLocation = false
    @State private var restoring = false

    var body: some View {
        @Bindable var app = app
        NavigationStack {
            List {
                if let me = app.activeProfile {
                    Section {
                        HStack(spacing: 14) {
                            GlyphTile(bird: me.bird, size: 64)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(me.name == "Me" ? "Your bird" : me.name).font(.footnote).foregroundStyle(Theme.muted)
                                Text(me.bird.name).font(.display(24))
                                Text(me.source).font(.footnote).foregroundStyle(Theme.muted)
                            }
                        }
                        .padding(.vertical, 4)
                        Button("Change bird") { editing = me }
                    }
                }

                if !store.isPro {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Panchapakshi Pro").font(.display(20)).foregroundStyle(Color(hex: 0xFFD88A))
                            Text("Plan any date, get alerts before your Ruling hours, and track the birds of family and friends.")
                                .font(.footnote).foregroundStyle(Color(hex: 0xF3E3C0))
                            Button("See plans") { showPaywall = true }
                                .buttonStyle(PrimaryButtonStyle())
                                .padding(.top, 4)
                        }
                        .padding(.vertical, 6)
                    }
                    .listRowBackground(LinearGradient(colors: [Color(hex: 0x3A2A12), Color(hex: 0x5A3F15), Color(hex: 0x2B1F45)], startPoint: .topLeading, endPoint: .bottomTrailing))
                }

                Section {
                    ForEach(app.profiles) { p in
                        Button {
                            app.activeProfileID = p.id
                        } label: {
                            HStack(spacing: 12) {
                                BirdGlyph(bird: p.bird, size: 26)
                                VStack(alignment: .leading) {
                                    Text(p.name)
                                    Text(p.bird.name).font(.caption).foregroundStyle(Theme.muted)
                                }
                                Spacer()
                                if p.id == app.activeProfile?.id {
                                    Image(systemName: "checkmark").foregroundStyle(Theme.gold)
                                }
                            }
                        }
                        .swipeActions {
                            if app.profiles.count > 1 {
                                Button("Delete", role: .destructive) { app.remove(p) }
                            }
                            Button("Edit") { editing = p }.tint(Theme.card2)
                        }
                    }
                    Button {
                        let limit = store.isPro ? AppConfig.proProfileLimit : AppConfig.freeProfileLimit
                        if app.profiles.count >= limit { showPaywall = !store.isPro } else { adding = true }
                    } label: {
                        HStack {
                            Label("Add a person", systemImage: "person.badge.plus")
                            Spacer()
                            if !store.isPro { ProBadge() }
                        }
                    }
                } header: {
                    Text("Family and friends")
                } footer: {
                    Text("Tap a person to see the app through their bird.")
                }

                Section("Settings") {
                    Button { showLocation = true } label: {
                        HStack {
                            Text("Location")
                            Spacer()
                            Text(app.effectivePlace.name).foregroundStyle(Theme.muted)
                        }
                    }
                    if store.isPro {
                        Toggle("Alerts before excellent windows", isOn: $app.alertsEnabled)
                            .onChange(of: app.alertsEnabled) { _, on in
                                Task {
                                    if on, !(await AlertScheduler.requestPermission()) { app.alertsEnabled = false }
                                    await app.rescheduleAlerts(isPro: store.isPro)
                                }
                            }
                        if app.alertsEnabled {
                            Picker("Remind me", selection: $app.alertLeadMinutes) {
                                ForEach([5, 10, 15, 30, 60], id: \.self) { Text("\($0) min before").tag($0) }
                            }
                            .onChange(of: app.alertLeadMinutes) { Task { await app.rescheduleAlerts(isPro: store.isPro) } }
                        }
                    } else {
                        Button { showPaywall = true } label: {
                            HStack { Text("Alerts before excellent windows"); Spacer(); ProBadge() }
                        }
                    }
                }

                Section {
                    NavigationLink("How timings are calculated") { AboutView() }
                    if !Store.isPersonalBuild {
                        Button {
                            restoring = true
                            Task { await store.restore(); restoring = false }
                        } label: {
                            HStack { Text("Restore purchases"); Spacer(); if restoring { ProgressView() } }
                        }
                        Link("Privacy policy", destination: AppConfig.privacyURL)
                        Link("Terms of use", destination: AppConfig.termsURL)
                    }
                    if store.isPro && !Store.isPersonalBuild {
                        Link("Manage subscription", destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                    }
                } footer: {
                    Text("Based on the classical Panchapakshi Shastra. For cultural and personal guidance only.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .foregroundStyle(Theme.ink)
            .navigationTitle("Profile")
            .sheet(item: $editing) { EditProfileView(editing: $0) }
            .sheet(isPresented: $adding) { EditProfileView(editing: nil) }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showLocation) { LocationPickerView() }
            .onChange(of: app.activeProfileID) { Task { await app.rescheduleAlerts(isPro: store.isPro) } }
        }
    }
}
