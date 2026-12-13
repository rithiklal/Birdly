import SwiftUI
import UIKit

@main
struct PanchapakshiApp: App {
    @State private var app = AppState()
    @State private var store = Store()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let tab = UITabBarAppearance()
        tab.configureWithDefaultBackground()
        tab.backgroundColor = UIColor(Theme.bg).withAlphaComponent(0.88)
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab

        let nav = UINavigationBarAppearance()
        nav.configureWithTransparentBackground()
        let serif = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .largeTitle).withDesign(.serif) ?? UIFontDescriptor.preferredFontDescriptor(withTextStyle: .largeTitle)
        nav.largeTitleTextAttributes = [.font: UIFont(descriptor: serif.withSymbolicTraits(.traitBold) ?? serif, size: 32),
                                        .foregroundColor: UIColor(Theme.ink)]
        nav.titleTextAttributes = [.foregroundColor: UIColor(Theme.ink)]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(Theme.gold)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await app.rescheduleAlerts(isPro: store.isPro) }
            }
        }
    }
}
