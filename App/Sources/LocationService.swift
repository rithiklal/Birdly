import Foundation
import CoreLocation
import PanchapakshiCore

/// Gets the device's location once and turns it into a named Place.
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var isLocating = false
    @Published var errorMessage: String?
    @Published var status: CLAuthorizationStatus = .notDetermined

    private let manager = CLLocationManager()
    private var completion: ((Place) -> Void)?

    override init() {
        super.init()
        status = manager.authorizationStatus
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func requestCurrentPlace(_ completion: @escaping (Place) -> Void) {
        self.completion = completion
        errorMessage = nil
        isLocating = true
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            isLocating = false
            errorMessage = "Location is off for this app. Turn it on in Settings, or search for your city."
        default:
            manager.requestLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        DispatchQueue.main.async {
            self.status = manager.authorizationStatus
            guard self.isLocating else { return }
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                manager.requestLocation()
            case .denied, .restricted:
                self.isLocating = false
                self.errorMessage = "Location is off for this app. You can search for your city instead."
            default:
                break
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            let place = await Self.place(for: location)
            self.isLocating = false
            self.completion?(place)
            self.completion = nil
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.isLocating = false
            self.errorMessage = "Couldn't find your location. Try again or search for your city."
        }
    }

    static func place(for location: CLLocation) async -> Place {
        let mark = try? await CLGeocoder().reverseGeocodeLocation(location).first
        return Place(name: mark?.locality ?? mark?.name ?? "Current location",
                     latitude: location.coordinate.latitude,
                     longitude: location.coordinate.longitude,
                     timeZoneID: (mark?.timeZone ?? .current).identifier)
    }

    /// City search by name.
    static func search(_ query: String) async -> [Place] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard q.count >= 2, let marks = try? await CLGeocoder().geocodeAddressString(q) else { return [] }
        return marks.compactMap { mark in
            guard let loc = mark.location else { return nil }
            let parts = [mark.locality ?? mark.name, mark.administrativeArea, mark.country].compactMap { $0 }
            var seen = Set<String>()
            let name = parts.filter { seen.insert($0).inserted }.joined(separator: ", ")
            return Place(name: name.isEmpty ? q : name,
                         latitude: loc.coordinate.latitude,
                         longitude: loc.coordinate.longitude,
                         timeZoneID: (mark.timeZone ?? .current).identifier)
        }
    }
}
