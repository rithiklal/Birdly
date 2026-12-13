import SwiftUI
import PanchapakshiCore

struct RootView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        Group {
            if app.hasOnboarded && app.activeProfile != nil {
                MainTabs()
            } else {
                OnboardingView()
            }
        }
        .animation(.easeInOut(duration: 0.35), value: app.hasOnboarded)
    }
}

struct MainTabs: View {
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            NowView()
                .tabItem { Label("Now", systemImage: "sun.max") }
                .tag(0)
            PlannerView()
                .tabItem { Label("Planner", systemImage: "calendar") }
                .tag(1)
            BirdsView()
                .tabItem { Label("Birds", systemImage: "bird") }
                .tag(2)
            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
                .tag(3)
        }
    }
}
