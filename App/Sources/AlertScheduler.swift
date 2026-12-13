import Foundation
import UserNotifications
import PanchapakshiCore

/// Local notifications before the user's excellent windows (Pro).
enum AlertScheduler {
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func reschedule(bird: Bird, name: String, place: Place, leadMinutes: Int, enabled: Bool) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard enabled else { return }

        let now = Date()
        let lead = TimeInterval(leadMinutes * 60)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = place.timeZone
        var requests: [UNNotificationRequest] = []

        for offset in 0..<6 {
            guard let day = cal.date(byAdding: .day, value: offset, to: now) else { continue }
            let schedule = PanchapakshiEngine.schedule(forCivilDate: day, place: place)
            for window in schedule.bestWindows(for: bird, minimum: .excellent) {
                let fire = window.start.addingTimeInterval(-lead)
                guard fire > now.addingTimeInterval(30) else { continue }
                let content = UNMutableNotificationContent()
                content.title = "\(bird.name) rises to power"
                content.body = "\(name == "You" ? "Your" : name + "'s") excellent window starts at \(window.start.time(in: place.timeZone)) and runs until \(window.end.time(in: place.timeZone))."
                content.sound = .default
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: fire.timeIntervalSince(now), repeats: false)
                requests.append(UNNotificationRequest(identifier: "pp-\(Int(window.start.timeIntervalSince1970))", content: content, trigger: trigger))
            }
        }
        // iOS keeps at most 64 pending requests per app.
        for request in requests.prefix(60) {
            try? await center.add(request)
        }
    }
}
