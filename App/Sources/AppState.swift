import Foundation
import Observation
import PanchapakshiCore

/// A person whose bird the app tracks.
struct Profile: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var bird: Bird
    /// How the bird was found, shown under the name, e.g. "Born under Ardra · Shukla paksha".
    var source: String
}

@Observable
final class AppState {
    var profiles: [Profile] = [] { didSet { save() } }
    var activeProfileID: UUID? { didSet { save() } }
    var place: Place? { didSet { save() } }
    var hasOnboarded = false { didSet { save() } }
    var alertsEnabled = false { didSet { save() } }
    var alertLeadMinutes = 15 { didSet { save() } }

    @ObservationIgnored private let key = "pp.state.v1"
    @ObservationIgnored private var loading = false

    private struct Persisted: Codable {
        var profiles: [Profile]
        var activeProfileID: UUID?
        var place: Place?
        var hasOnboarded: Bool
        var alertsEnabled: Bool
        var alertLeadMinutes: Int
    }

    init() {
        loading = true
        if let data = UserDefaults.standard.data(forKey: key),
           let p = try? JSONDecoder().decode(Persisted.self, from: data) {
            profiles = p.profiles
            activeProfileID = p.activeProfileID
            place = p.place
            hasOnboarded = p.hasOnboarded
            alertsEnabled = p.alertsEnabled
            alertLeadMinutes = p.alertLeadMinutes
        }
        loading = false
    }

    private func save() {
        guard !loading else { return }
        let p = Persisted(profiles: profiles, activeProfileID: activeProfileID, place: place,
                          hasOnboarded: hasOnboarded, alertsEnabled: alertsEnabled, alertLeadMinutes: alertLeadMinutes)
        if let data = try? JSONEncoder().encode(p) { UserDefaults.standard.set(data, forKey: key) }
    }

    var activeProfile: Profile? {
        profiles.first { $0.id == activeProfileID } ?? profiles.first
    }

    /// The bird the app is currently showing.
    var bird: Bird { activeProfile?.bird ?? .vulture }

    var effectivePlace: Place { place ?? .chennai }

    func upsert(_ profile: Profile, makeActive: Bool = true) {
        if let i = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[i] = profile
        } else {
            profiles.append(profile)
        }
        if makeActive { activeProfileID = profile.id }
    }

    func remove(_ profile: Profile) {
        profiles.removeAll { $0.id == profile.id }
        if activeProfileID == profile.id { activeProfileID = profiles.first?.id }
    }

    func rescheduleAlerts(isPro: Bool) async {
        await AlertScheduler.reschedule(bird: bird,
                                        name: activeProfile?.name ?? "You",
                                        place: effectivePlace,
                                        leadMinutes: alertLeadMinutes,
                                        enabled: alertsEnabled && isPro)
    }
}
